import Foundation

/// Coordinates bounded, recursive filesystem discovery.
public struct FileSystemScanner: FileSystemScannerProtocol, Sendable {
    private let fileEnumerator: FileEnumerator
    private let folderAggregator: FolderAggregator

    /// Creates a scanner backed by native Foundation filesystem APIs.
    public init() {
        fileEnumerator = FileEnumerator()
        folderAggregator = FolderAggregator()
    }

    init(
        fileEnumerator: FileEnumerator,
        folderAggregator: FolderAggregator = FolderAggregator()
    ) {
        self.fileEnumerator = fileEnumerator
        self.folderAggregator = folderAggregator
    }

    /// Discovers a file or directory hierarchy and calculates its storage totals.
    public func scan(
        at rootURL: URL,
        configuration: ScannerConfiguration = ScannerConfiguration(),
        cancellation: ScannerCancellation = ScannerCancellation(),
        progress: ScannerProgressHandler? = nil
    ) async throws -> ScanResult {
        let root = rootURL.standardizedFileURL
        let excludedPaths = try validatedExcludedPaths(
            root: root,
            configuration: configuration
        )
        let startedAt = Date()
        let progressReporter = ScannerProgressReporter(handler: progress)
        let context = ScanContext(
            configuration: configuration,
            excludedPaths: excludedPaths,
            cancellation: cancellation,
            progressReporter: progressReporter
        )

        await progressReporter.begin(at: root.path)

        do {
            try checkCancellation(cancellation)
            let node = try await scanItem(
                at: root,
                depth: 0,
                ancestorDirectoryPaths: [],
                context: context
            )
            try checkCancellation(cancellation)

            let summary = try storageSummary(for: node, rootURL: root)
            let completedAt = Date()
            await progressReporter.finish(at: root.path)

            return ScanResult(
                id: UUID(),
                root: node,
                summary: summary,
                startedAt: startedAt,
                completedAt: completedAt,
                durationInSeconds: max(0, completedAt.timeIntervalSince(startedAt))
            )
        } catch is CancellationError {
            throw ScannerError.cancelled
        } catch let error as ScannerError {
            throw error
        }
    }
}

private extension FileSystemScanner {
    private func scanItem(
        at url: URL,
        depth: Int,
        ancestorDirectoryPaths: Set<String>,
        context: ScanContext
    ) async throws -> ScanNode {
        try checkCancellation(context.cancellation)

        let entry = try fileEnumerator.entry(
            at: url,
            followSymlinks: context.configuration.followSymlinks
        )

        guard entry.isDirectory else {
            return await fileNode(for: entry, progressReporter: context.progressReporter)
        }

        return try await folderNode(
            for: entry,
            depth: depth,
            ancestorDirectoryPaths: ancestorDirectoryPaths,
            context: context
        )
    }

    private func fileNode(
        for entry: FileSystemEntry,
        progressReporter: ScannerProgressReporter
    ) async -> ScanNode {
        let metadata = FileMetadata(
            sizeInBytes: entry.sizeInBytes,
            creationDate: entry.creationDate,
            modificationDate: entry.modificationDate,
            isHidden: entry.isHidden,
            isSymbolicLink: entry.isSymbolicLink
        )
        await progressReporter.recordFile(at: entry.url.path, bytes: entry.sizeInBytes)

        return ScanNode(
            path: entry.url.path,
            name: displayName(for: entry.url),
            content: .file(metadata)
        )
    }

    private func folderNode(
        for entry: FileSystemEntry,
        depth: Int,
        ancestorDirectoryPaths: Set<String>,
        context: ScanContext
    ) async throws -> ScanNode {
        let url = entry.url
        let children = try await folderChildren(
            for: entry,
            depth: depth,
            ancestorDirectoryPaths: ancestorDirectoryPaths,
            context: context
        )

        try checkCancellation(context.cancellation)
        let baseMetadata = FolderMetadata(
            sizeInBytes: 0,
            fileCount: 0,
            folderCount: 0,
            creationDate: entry.creationDate,
            modificationDate: entry.modificationDate,
            isHidden: entry.isHidden,
            isSymbolicLink: entry.isSymbolicLink
        )
        let metadata = try folderAggregator.aggregate(
            path: url.path,
            children: children,
            baseMetadata: baseMetadata
        )
        await context.progressReporter.recordFolder(at: url.path)

        return ScanNode(
            path: url.path,
            name: displayName(for: url),
            content: .folder(metadata),
            children: children
        )
    }

    private func folderChildren(
        for entry: FileSystemEntry,
        depth: Int,
        ancestorDirectoryPaths: Set<String>,
        context: ScanContext
    ) async throws -> [ScanNode] {
        let url = entry.url
        let canonicalPath = entry.canonicalDirectoryPath ?? url.path
        let reachedCycle = ancestorDirectoryPaths.contains(canonicalPath)
        let maximumDepth = context.configuration.maximumDepth
        let reachedMaximumDepth = maximumDepth.map { depth >= $0 } ?? false

        guard !reachedCycle, !reachedMaximumDepth else {
            return []
        }

        var nextAncestors = ancestorDirectoryPaths
        nextAncestors.insert(canonicalPath)

        let enumerationURL =
            entry.isSymbolicLink
            ? URL(fileURLWithPath: canonicalPath, isDirectory: true)
            : url
        let enumeratedURLs = try fileEnumerator.children(
            of: enumerationURL,
            includeHiddenFiles: context.configuration.includeHiddenFiles
        )
        let childURLs = enumeratedURLs.map { childURL in
            guard entry.isSymbolicLink else {
                return childURL
            }
            return url.appendingPathComponent(childURL.lastPathComponent)
        }.filter { !context.excludedPaths.contains($0.standardizedFileURL.path) }

        try checkCancellation(context.cancellation)
        return try await scanChildren(
            childURLs,
            depth: depth + 1,
            ancestorDirectoryPaths: nextAncestors,
            context: context
        )
    }

    private func scanChildren(
        _ urls: [URL],
        depth: Int,
        ancestorDirectoryPaths: Set<String>,
        context: ScanContext
    ) async throws -> [ScanNode] {
        guard !urls.isEmpty else {
            return []
        }

        return try await withThrowingTaskGroup(of: IndexedScanNode.self) { group in
            let initialTaskCount = min(context.configuration.maximumConcurrentTasks, urls.count)
            var nextIndex = initialTaskCount
            var results = [ScanNode?](repeating: nil, count: urls.count)

            for index in 0..<initialTaskCount {
                let childURL = urls[index]
                group.addTask {
                    let node = try await scanItem(
                        at: childURL,
                        depth: depth,
                        ancestorDirectoryPaths: ancestorDirectoryPaths,
                        context: context
                    )
                    return (index: index, node: node)
                }
            }

            while let result = try await group.next() {
                results[result.index] = result.node

                if nextIndex < urls.count {
                    let index = nextIndex
                    let childURL = urls[index]
                    nextIndex += 1

                    group.addTask {
                        let node = try await scanItem(
                            at: childURL,
                            depth: depth,
                            ancestorDirectoryPaths: ancestorDirectoryPaths,
                            context: context
                        )
                        return (index: index, node: node)
                    }
                }
            }

            return results.compactMap { $0 }
        }
    }

    private func validatedExcludedPaths(
        root: URL,
        configuration: ScannerConfiguration
    ) throws -> Set<String> {
        guard root.isFileURL else {
            throw ScannerError.unsupportedURL(root.absoluteString)
        }

        if let maximumDepth = configuration.maximumDepth, maximumDepth < 0 {
            throw ScannerError.invalidConfiguration(
                reason: "maximumDepth must be zero or greater"
            )
        }

        guard configuration.maximumConcurrentTasks > 0 else {
            throw ScannerError.invalidConfiguration(
                reason: "maximumConcurrentTasks must be greater than zero"
            )
        }

        guard configuration.excludedPaths.allSatisfy(\.isFileURL) else {
            throw ScannerError.invalidConfiguration(
                reason: "excludedPaths must contain only file URLs"
            )
        }

        let paths = Set(configuration.excludedPaths.map { $0.standardizedFileURL.path })
        guard !paths.contains(root.path) else {
            throw ScannerError.excludedRoot(path: root.path)
        }
        return paths
    }

    private func storageSummary(for root: ScanNode, rootURL: URL) throws -> StorageSummary {
        let fileSystemAttributes: [FileAttributeKey: Any]
        let capacityURL: URL

        switch root.content {
        case .file:
            capacityURL = rootURL.deletingLastPathComponent()
        case .folder:
            capacityURL = rootURL
        }

        do {
            fileSystemAttributes = try FileManager.default.attributesOfFileSystem(
                forPath: capacityURL.path
            )
        } catch {
            throw ScannerError.metadataFailure(for: rootURL.path, error: error)
        }

        let totalCapacity = size(from: fileSystemAttributes[.systemSize])
        let freeCapacity = size(from: fileSystemAttributes[.systemFreeSize])
        let usedCapacity = totalCapacity >= freeCapacity ? totalCapacity - freeCapacity : 0

        switch root.content {
        case .file(let metadata):
            return StorageSummary(
                totalCapacityInBytes: totalCapacity,
                usedCapacityInBytes: usedCapacity,
                freeCapacityInBytes: freeCapacity,
                scannedSizeInBytes: metadata.sizeInBytes,
                fileCount: 1,
                folderCount: 0
            )
        case .folder(let metadata):
            let (folderCount, overflow) = metadata.folderCount.addingReportingOverflow(1)
            guard !overflow else {
                throw ScannerError.arithmeticOverflow(path: root.path)
            }

            return StorageSummary(
                totalCapacityInBytes: totalCapacity,
                usedCapacityInBytes: usedCapacity,
                freeCapacityInBytes: freeCapacity,
                scannedSizeInBytes: metadata.sizeInBytes,
                fileCount: metadata.fileCount,
                folderCount: folderCount
            )
        }
    }

    private func size(from value: Any?) -> UInt64 {
        (value as? NSNumber)?.uint64Value ?? 0
    }

    private func displayName(for url: URL) -> String {
        let name = url.lastPathComponent
        return name.isEmpty ? url.path : name
    }

    private func checkCancellation(_ cancellation: ScannerCancellation) throws {
        guard !cancellation.isCancelled, !Task.isCancelled else {
            throw ScannerError.cancelled
        }
    }
}

private struct ScanContext: Sendable {
    let configuration: ScannerConfiguration
    let excludedPaths: Set<String>
    let cancellation: ScannerCancellation
    let progressReporter: ScannerProgressReporter
}

private typealias IndexedScanNode = (index: Int, node: ScanNode)
