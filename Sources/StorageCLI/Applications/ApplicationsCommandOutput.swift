import StorageCore

/// Versioned machine-readable output produced by `owly applications`.
public struct ApplicationsCommandOutput: Codable, Equatable, Hashable, Sendable {
    /// The current Applications-output schema version.
    public static let currentSchemaVersion = 1

    /// The schema version used by this payload.
    public let schemaVersion: Int

    /// The stable command discriminator.
    public let command: String

    /// The analyzed root path.
    public let rootPath: String

    /// The optional application lookup text.
    public let query: String?

    /// The number of applications detected in the complete analysis.
    public let detectedApplications: Int

    /// Nonoverlapping logical bytes represented by the analysis.
    public let totalBytes: UInt64

    /// Bytes without rule-authored application attribution.
    public let unattributedBytes: UInt64

    /// Nodes without rule-authored application attribution.
    public let unattributedNodes: UInt64

    /// All applications, or the selected detail result when a query was supplied.
    public let applications: [ApplicationAttribution]

    /// Creates a stable version-one Applications payload.
    public init(
        rootPath: String,
        query: String?,
        detectedApplications: Int,
        totalBytes: UInt64,
        unattributedBytes: UInt64,
        unattributedNodes: UInt64,
        applications: [ApplicationAttribution]
    ) {
        schemaVersion = Self.currentSchemaVersion
        command = "applications"
        self.rootPath = rootPath
        self.query = query
        self.detectedApplications = detectedApplications
        self.totalBytes = totalBytes
        self.unattributedBytes = unattributedBytes
        self.unattributedNodes = unattributedNodes
        self.applications = applications
    }
}
