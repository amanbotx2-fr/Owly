/// Owly's human-readable description of a file or folder.
public struct Explanation: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The filesystem path being explained.
    public let path: String

    /// The application or technology that owns the path, when known.
    public let owner: String?

    /// The reason the file or folder exists.
    public let purpose: String

    /// The level of caution associated with removing the item.
    public let riskLevel: RiskLevel

    /// The expected effect of removing the item.
    public let removalImpact: String

    /// The confidence in the explanation, represented from zero through one.
    public let confidence: Double

    /// The path-based stable identity of the explanation.
    public var id: String {
        path
    }

    /// Creates an explanation for a filesystem path.
    public init(
        path: String,
        owner: String? = nil,
        purpose: String,
        riskLevel: RiskLevel,
        removalImpact: String,
        confidence: Double
    ) {
        self.path = path
        self.owner = owner
        self.purpose = purpose
        self.riskLevel = riskLevel
        self.removalImpact = removalImpact
        self.confidence = confidence
    }
}
