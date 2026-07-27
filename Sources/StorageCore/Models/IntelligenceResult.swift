import Foundation

/// The explanation and recommendation data associated with a completed scan.
public struct IntelligenceResult: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The stable identifier of the intelligence result.
    public let id: UUID

    /// The scan identifier from which this result was derived.
    public let scanResultID: UUID

    /// The time at which the intelligence data was produced.
    public let generatedAt: Date

    /// Human-readable explanations for understood paths.
    public let explanations: [Explanation]

    /// Actionable recommendations associated with the scan.
    public let recommendations: [Recommendation]

    /// Paths for which deterministic knowledge was unavailable.
    public let unexplainedPaths: [String]

    /// Creates an intelligence result for a completed scan.
    public init(
        id: UUID,
        scanResultID: UUID,
        generatedAt: Date,
        explanations: [Explanation],
        recommendations: [Recommendation],
        unexplainedPaths: [String]
    ) {
        self.id = id
        self.scanResultID = scanResultID
        self.generatedAt = generatedAt
        self.explanations = explanations
        self.recommendations = recommendations
        self.unexplainedPaths = unexplainedPaths
    }
}
