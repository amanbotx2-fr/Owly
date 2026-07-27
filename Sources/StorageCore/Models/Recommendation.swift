import Foundation

/// An actionable storage recommendation presented to an Owly user.
public struct Recommendation: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The stable identifier of the recommendation.
    public let id: UUID

    /// A short human-readable recommendation title.
    public let title: String

    /// A fuller explanation of why the recommendation was produced.
    public let details: String

    /// The filesystem path associated with the recommendation, when applicable.
    public let path: String?

    /// The level of caution associated with acting on the recommendation.
    public let riskLevel: RiskLevel

    /// The expected effect of removing the associated content.
    public let removalImpact: String

    /// The estimated amount of storage that could be recovered in bytes.
    public let estimatedRecoverableBytes: UInt64

    /// Creates a storage recommendation.
    public init(
        id: UUID,
        title: String,
        details: String,
        path: String? = nil,
        riskLevel: RiskLevel,
        removalImpact: String,
        estimatedRecoverableBytes: UInt64
    ) {
        self.id = id
        self.title = title
        self.details = details
        self.path = path
        self.riskLevel = riskLevel
        self.removalImpact = removalImpact
        self.estimatedRecoverableBytes = estimatedRecoverableBytes
    }
}
