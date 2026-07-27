import Foundation

/// Aggregates already-discovered child nodes into folder metadata.
public struct FolderAggregator: Sendable {
    /// Creates a folder metadata aggregator.
    public init() {}

    /// Calculates recursive byte and item totals for a folder's direct children.
    ///
    /// Child folders are expected to contain their own previously aggregated metadata. Dates and
    /// filesystem flags are copied from `baseMetadata`; its totals are replaced.
    public func aggregate(
        path: String,
        children: [ScanNode],
        baseMetadata: FolderMetadata
    ) throws -> FolderMetadata {
        var sizeInBytes: UInt64 = 0
        var fileCount: UInt64 = 0
        var folderCount: UInt64 = 0

        for child in children {
            switch child.content {
            case .file(let metadata):
                sizeInBytes = try adding(sizeInBytes, metadata.sizeInBytes, path: path)
                fileCount = try adding(fileCount, 1, path: path)
            case .folder(let metadata):
                sizeInBytes = try adding(sizeInBytes, metadata.sizeInBytes, path: path)
                fileCount = try adding(fileCount, metadata.fileCount, path: path)
                folderCount = try adding(folderCount, metadata.folderCount, path: path)
                folderCount = try adding(folderCount, 1, path: path)
            }
        }

        return FolderMetadata(
            sizeInBytes: sizeInBytes,
            fileCount: fileCount,
            folderCount: folderCount,
            creationDate: baseMetadata.creationDate,
            modificationDate: baseMetadata.modificationDate,
            isHidden: baseMetadata.isHidden,
            isSymbolicLink: baseMetadata.isSymbolicLink
        )
    }

    private func adding(_ first: UInt64, _ second: UInt64, path: String) throws -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        guard !overflow else {
            throw ScannerError.arithmeticOverflow(path: path)
        }
        return sum
    }
}
