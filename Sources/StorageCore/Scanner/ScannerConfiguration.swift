import Foundation

/// Immutable options that control one filesystem scan.
public struct ScannerConfiguration: Codable, Equatable, Hashable, Sendable {
    /// The deepest level to inspect relative to the scan root, or `nil` for no limit.
    ///
    /// The root is depth zero. A value of zero therefore returns metadata for the root without
    /// enumerating its contents.
    public let maximumDepth: Int?

    /// Whether symbolic links should be followed.
    ///
    /// When disabled, links are represented as zero-byte file nodes and are never traversed.
    public let followSymlinks: Bool

    /// Whether filesystem items marked as hidden should be included.
    public let includeHiddenFiles: Bool

    /// File URLs whose entries and descendants should be omitted from the scan.
    public let excludedPaths: [URL]

    /// The maximum number of child entries scheduled concurrently for each directory.
    public let maximumConcurrentTasks: Int

    /// Creates filesystem scanner options.
    public init(
        maximumDepth: Int? = nil,
        followSymlinks: Bool = false,
        includeHiddenFiles: Bool = false,
        excludedPaths: [URL] = [],
        maximumConcurrentTasks: Int = 8
    ) {
        self.maximumDepth = maximumDepth
        self.followSymlinks = followSymlinks
        self.includeHiddenFiles = includeHiddenFiles
        self.excludedPaths = excludedPaths
        self.maximumConcurrentTasks = maximumConcurrentTasks
    }
}
