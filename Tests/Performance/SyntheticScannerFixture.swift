import Foundation

@testable import StorageCore

final class SyntheticScannerFixture {
    let scanner: FileSystemScanner
    private let rootURL: URL

    init(dataset: SyntheticBenchmarkDataset) throws {
        rootURL = FileManager.default.temporaryDirectory.appendingPathComponent(
            "OwlyPerformanceScanner-\(ProcessInfo.processInfo.processIdentifier)",
            isDirectory: true
        )
        if FileManager.default.fileExists(atPath: rootURL.path) {
            try FileManager.default.removeItem(at: rootURL)
        }
        try FileManager.default.createDirectory(
            at: rootURL,
            withIntermediateDirectories: false
        )

        let virtual = Self.virtualFileSystem(
            root: dataset.root,
            rootURL: rootURL
        )
        let enumerator = FileEnumerator(
            directoryContentsProvider: { directory, _ in
                virtual.children[directory.standardizedFileURL.path, default: []]
            },
            entryProvider: { url, _ in
                guard let entry = virtual.entries[url.standardizedFileURL.path] else {
                    throw ScannerError.itemNotFound(path: url.path)
                }
                return entry
            }
        )
        scanner = FileSystemScanner(fileEnumerator: enumerator)
    }

    deinit {
        try? FileManager.default.removeItem(at: rootURL)
    }

    var scanURL: URL {
        rootURL
    }

    private static func virtualFileSystem(
        root: ScanNode,
        rootURL: URL
    ) -> VirtualFileSystem {
        var entries: [String: FileSystemEntry] = [:]
        var children: [String: [URL]] = [:]
        var pending = [root]

        while let node = pending.popLast() {
            let url = virtualURL(
                for: node.path,
                rootPath: root.path,
                rootURL: rootURL
            )
            let isDirectory = node.content.kind == .folder
            let size: UInt64

            switch node.content {
            case .file(let metadata):
                size = metadata.sizeInBytes
            case .folder:
                size = 0
            }

            entries[url.standardizedFileURL.path] = FileSystemEntry(
                url: url,
                isDirectory: isDirectory,
                sizeInBytes: size,
                creationDate: SyntheticBenchmarkDataset.generatedAt,
                modificationDate: SyntheticBenchmarkDataset.generatedAt,
                isHidden: false,
                isSymbolicLink: false,
                canonicalDirectoryPath: isDirectory
                    ? url.standardizedFileURL.path
                    : nil
            )
            children[url.standardizedFileURL.path] = node.children.map {
                virtualURL(
                    for: $0.path,
                    rootPath: root.path,
                    rootURL: rootURL
                )
            }
            pending.append(contentsOf: node.children)
        }

        return VirtualFileSystem(
            entries: entries,
            children: children
        )
    }

    private static func virtualURL(
        for path: String,
        rootPath: String,
        rootURL: URL
    ) -> URL {
        guard path != rootPath else {
            return rootURL
        }
        let relativePath = String(path.dropFirst(rootPath.count + 1))
        return rootURL.appendingPathComponent(relativePath)
    }
}

private struct VirtualFileSystem: Sendable {
    let entries: [String: FileSystemEntry]
    let children: [String: [URL]]
}

struct BenchmarkScannerStub: FileSystemScannerProtocol {
    let result: ScanResult

    func scan(
        at _: URL,
        configuration _: ScannerConfiguration,
        cancellation _: ScannerCancellation,
        progress _: ScannerProgressHandler?
    ) async throws -> ScanResult {
        result
    }
}
