import Foundation

/// Aggregated filesystem metadata captured for a folder in a storage scan.
public struct FolderMetadata: Codable, Equatable, Hashable, Sendable {
    /// The aggregate logical size of the folder contents in bytes.
    public let sizeInBytes: UInt64

    /// The number of files represented by the folder.
    public let fileCount: UInt64

    /// The number of descendant folders represented by the folder.
    public let folderCount: UInt64

    /// The folder creation date when the filesystem provides one.
    public let creationDate: Date?

    /// The folder modification date when the filesystem provides one.
    public let modificationDate: Date?

    /// Whether the folder is hidden from normal Finder views.
    public let isHidden: Bool

    /// Whether the item is a symbolic link to another filesystem location.
    public let isSymbolicLink: Bool

    /// Creates metadata for a folder.
    public init(
        sizeInBytes: UInt64,
        fileCount: UInt64,
        folderCount: UInt64,
        creationDate: Date? = nil,
        modificationDate: Date? = nil,
        isHidden: Bool = false,
        isSymbolicLink: Bool = false
    ) {
        self.sizeInBytes = sizeInBytes
        self.fileCount = fileCount
        self.folderCount = folderCount
        self.creationDate = creationDate
        self.modificationDate = modificationDate
        self.isHidden = isHidden
        self.isSymbolicLink = isSymbolicLink
    }
}
