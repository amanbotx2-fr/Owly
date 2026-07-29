import Foundation

/// Reads filesystem entries and immediate directory contents using native Foundation APIs.
public struct FileEnumerator: Sendable {
    typealias DirectoryContentsProvider = @Sendable (URL, Bool) throws -> [URL]
    typealias EntryProvider = @Sendable (URL, Bool) throws -> FileSystemEntry

    private let directoryContentsProvider: DirectoryContentsProvider
    private let entryProvider: EntryProvider?

    /// Creates an enumerator backed by `FileManager`.
    public init() {
        entryProvider = nil
        directoryContentsProvider = { directory, includeHiddenFiles in
            let options: FileManager.DirectoryEnumerationOptions =
                includeHiddenFiles ? [] : [.skipsHiddenFiles]

            return try FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil,
                options: options
            )
        }
    }

    init(directoryContentsProvider: @escaping DirectoryContentsProvider) {
        self.directoryContentsProvider = directoryContentsProvider
        entryProvider = nil
    }

    init(
        directoryContentsProvider: @escaping DirectoryContentsProvider,
        entryProvider: @escaping EntryProvider
    ) {
        self.directoryContentsProvider = directoryContentsProvider
        self.entryProvider = entryProvider
    }

    /// Returns the immediate children of a directory.
    ///
    /// Recursion is coordinated by `FileSystemScanner` so child work can be bounded and
    /// cancelled between entries.
    public func children(
        of directory: URL,
        includeHiddenFiles: Bool
    ) throws -> [URL] {
        do {
            return try directoryContentsProvider(directory, includeHiddenFiles)
        } catch {
            throw ScannerError.enumerationFailure(for: directory.path, error: error)
        }
    }

    func entry(at url: URL, followSymlinks: Bool) throws -> FileSystemEntry {
        if let entryProvider {
            do {
                return try entryProvider(url, followSymlinks)
            } catch let error as ScannerError {
                throw error
            } catch {
                throw ScannerError.metadataFailure(for: url.path, error: error)
            }
        }

        let itemAttributes = try attributes(at: url, reportedPath: url.path)
        let fileType = itemAttributes[.type] as? FileAttributeType
        let isSymbolicLink = fileType == .typeSymbolicLink
        let isHidden = url.lastPathComponent.hasPrefix(".") || resourceIsHidden(at: url)

        if isSymbolicLink {
            return try symbolicLinkEntry(
                at: url,
                attributes: itemAttributes,
                isHidden: isHidden,
                followSymlinks: followSymlinks
            )
        }

        let isDirectory = fileType == .typeDirectory
        return FileSystemEntry(
            url: url,
            isDirectory: isDirectory,
            sizeInBytes: isDirectory ? 0 : size(from: itemAttributes),
            creationDate: itemAttributes[.creationDate] as? Date,
            modificationDate: itemAttributes[.modificationDate] as? Date,
            isHidden: isHidden,
            isSymbolicLink: false,
            canonicalDirectoryPath: isDirectory
                ? url.resolvingSymlinksInPath().standardizedFileURL.path : nil
        )
    }

    private func symbolicLinkEntry(
        at url: URL,
        attributes itemAttributes: [FileAttributeKey: Any],
        isHidden: Bool,
        followSymlinks: Bool
    ) throws -> FileSystemEntry {
        guard followSymlinks else {
            return FileSystemEntry(
                url: url,
                isDirectory: false,
                sizeInBytes: 0,
                creationDate: itemAttributes[.creationDate] as? Date,
                modificationDate: itemAttributes[.modificationDate] as? Date,
                isHidden: isHidden,
                isSymbolicLink: true,
                canonicalDirectoryPath: nil
            )
        }

        let destination = url.resolvingSymlinksInPath().standardizedFileURL
        guard destination.path != url.standardizedFileURL.path else {
            throw ScannerError.brokenSymbolicLink(path: url.path)
        }

        let destinationAttributes = try resolvedAttributes(
            at: destination,
            linkPath: url.path
        )
        let destinationType = destinationAttributes[.type] as? FileAttributeType
        guard destinationType != .typeSymbolicLink else {
            throw ScannerError.brokenSymbolicLink(path: url.path)
        }
        let isDirectory = destinationType == .typeDirectory

        return FileSystemEntry(
            url: url,
            isDirectory: isDirectory,
            sizeInBytes: isDirectory ? 0 : size(from: destinationAttributes),
            creationDate: destinationAttributes[.creationDate] as? Date,
            modificationDate: destinationAttributes[.modificationDate] as? Date,
            isHidden: isHidden,
            isSymbolicLink: true,
            canonicalDirectoryPath: isDirectory ? destination.path : nil
        )
    }

    private func resolvedAttributes(
        at destination: URL,
        linkPath: String
    ) throws -> [FileAttributeKey: Any] {
        do {
            return try attributes(at: destination, reportedPath: linkPath)
        } catch let error as ScannerError {
            guard case .itemNotFound = error else {
                throw error
            }
            throw ScannerError.brokenSymbolicLink(path: linkPath)
        }
    }

    private func attributes(
        at url: URL,
        reportedPath: String
    ) throws -> [FileAttributeKey: Any] {
        do {
            return try FileManager.default.attributesOfItem(atPath: url.path)
        } catch {
            throw ScannerError.metadataFailure(for: reportedPath, error: error)
        }
    }

    private func resourceIsHidden(at url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isHiddenKey]).isHidden) ?? false
    }

    private func size(from attributes: [FileAttributeKey: Any]) -> UInt64 {
        (attributes[.size] as? NSNumber)?.uint64Value ?? 0
    }
}

struct FileSystemEntry: Sendable {
    let url: URL
    let isDirectory: Bool
    let sizeInBytes: UInt64
    let creationDate: Date?
    let modificationDate: Date?
    let isHidden: Bool
    let isSymbolicLink: Bool
    let canonicalDirectoryPath: String?
}
