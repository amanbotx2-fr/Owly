/// A deterministic knowledge entry describing a known storage location.
public struct Rule: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The stable, human-readable identifier of the rule.
    public let id: String

    /// The display name of the known application or technology.
    public let name: String

    /// The filesystem patterns associated with the rule.
    public let pathPatterns: [String]

    /// The application or technology that owns matching paths.
    public let owner: String

    /// The purpose of the matching files or folders.
    public let purpose: String

    /// The human-readable explanation supplied by the knowledge entry.
    public let explanation: String

    /// The level of caution associated with matching content.
    public let riskLevel: RiskLevel

    /// A deterministic cleanup strategy description, when the rule defines one.
    public let cleanupStrategy: String?

    /// The rule's storage recovery estimate in bytes, when known.
    public let estimatedRecoverableBytes: UInt64?

    /// Creates a deterministic storage knowledge rule.
    public init(
        id: String,
        name: String,
        pathPatterns: [String],
        owner: String,
        purpose: String,
        explanation: String,
        riskLevel: RiskLevel,
        cleanupStrategy: String? = nil,
        estimatedRecoverableBytes: UInt64? = nil
    ) {
        self.id = id
        self.name = name
        self.pathPatterns = pathPatterns
        self.owner = owner
        self.purpose = purpose
        self.explanation = explanation
        self.riskLevel = riskLevel
        self.cleanupStrategy = cleanupStrategy
        self.estimatedRecoverableBytes = estimatedRecoverableBytes
    }
}
