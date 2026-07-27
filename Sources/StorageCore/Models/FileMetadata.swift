import Foundation

/// Filesystem metadata captured for a file in a storage scan.
public struct FileMetadata: Codable, Equatable, Hashable, Sendable {
    /// The logical size of the file in bytes.
    public let sizeInBytes: UInt64

    /// The file creation date when the filesystem provides one.
    public let creationDate: Date?

    /// The file modification date when the filesystem provides one.
    public let modificationDate: Date?

    /// Whether the file is hidden from normal Finder views.
    public let isHidden: Bool

    /// Whether the item is a symbolic link to another filesystem location.
    public let isSymbolicLink: Bool

    /// Creates metadata for a file.
    public init(
        sizeInBytes: UInt64,
        creationDate: Date? = nil,
        modificationDate: Date? = nil,
        isHidden: Bool = false,
        isSymbolicLink: Bool = false
    ) {
        self.sizeInBytes = sizeInBytes
        self.creationDate = creationDate
        self.modificationDate = modificationDate
        self.isHidden = isHidden
        self.isSymbolicLink = isSymbolicLink
    }
}
