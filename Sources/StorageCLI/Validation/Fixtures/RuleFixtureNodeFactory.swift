import Foundation
import StorageCore

/// Converts optional fixture metadata into one synthetic in-memory scan node.
struct RuleFixtureNodeFactory: Sendable {
    func makeNode(for fixture: RuleFixture) -> ScanNode {
        let metadata = fixture.metadata
        let size = metadata?.logicalSizeBytes ?? 0
        let content = content(metadata: metadata, size: size)
        let name = NSString(string: fixture.path).lastPathComponent
        return ScanNode(
            path: fixture.path,
            name: name.isEmpty ? fixture.path : name,
            content: content
        )
    }

    func makeFolderNode(path: String, logicalSizeBytes: UInt64 = 0) -> ScanNode {
        let name = NSString(string: path).lastPathComponent
        return ScanNode(
            path: path,
            name: name.isEmpty ? path : name,
            content: .folder(
                FolderMetadata(
                    sizeInBytes: logicalSizeBytes,
                    fileCount: 0,
                    folderCount: 0
                )
            )
        )
    }

    private func content(
        metadata: RuleFixtureMetadata?,
        size: UInt64
    ) -> ScanNode.Content {
        if metadata?.kind == .file {
            return .file(
                FileMetadata(
                    sizeInBytes: size,
                    isHidden: metadata?.hidden ?? false,
                    isSymbolicLink: metadata?.symbolicLink ?? false
                )
            )
        }
        return .folder(
            FolderMetadata(
                sizeInBytes: size,
                fileCount: metadata?.fileCount ?? 0,
                folderCount: metadata?.folderCount ?? 0,
                isHidden: metadata?.hidden ?? false,
                isSymbolicLink: metadata?.symbolicLink ?? false
            )
        )
    }
}
