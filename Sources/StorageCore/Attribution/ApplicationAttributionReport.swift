/// Immutable application-level attribution derived from one completed storage analysis.
public struct ApplicationAttributionReport: Codable, Equatable, Hashable, Sendable {
    /// The analyzed root path.
    public let rootPath: String

    /// Nonoverlapping logical bytes represented by the complete scan hierarchy.
    public let totalBytes: UInt64

    /// Bytes that could not be associated with rule-authored application metadata.
    public let unattributedBytes: UInt64

    /// Nodes that could not be associated with rule-authored application metadata.
    public let unattributedNodes: UInt64

    /// Applications ordered by total storage and then name.
    public let applications: [ApplicationAttribution]

    /// Creates an immutable attribution report.
    public init(
        rootPath: String,
        totalBytes: UInt64,
        unattributedBytes: UInt64,
        unattributedNodes: UInt64,
        applications: [ApplicationAttribution]
    ) {
        self.rootPath = rootPath
        self.totalBytes = totalBytes
        self.unattributedBytes = unattributedBytes
        self.unattributedNodes = unattributedNodes
        self.applications = applications
    }
}
