import Foundation

/// The explanation and recommendation data associated with a completed scan.
public struct IntelligenceResult: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The stable identifier of the intelligence result.
    public let id: UUID

    /// The scan identifier from which this result was derived.
    public let scanResultID: UUID

    /// The time at which the intelligence data was produced.
    public let generatedAt: Date

    /// Structured per-node intelligence in deterministic tree order.
    public let analyses: [IntelligenceAnalysis]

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
        analyses: [IntelligenceAnalysis] = [],
        explanations: [Explanation],
        recommendations: [Recommendation],
        unexplainedPaths: [String]
    ) {
        self.id = id
        self.scanResultID = scanResultID
        self.generatedAt = generatedAt
        self.analyses = analyses
        self.explanations = explanations
        self.recommendations = recommendations
        self.unexplainedPaths = unexplainedPaths
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case scanResultID
        case generatedAt
        case analyses
        case explanations
        case recommendations
        case unexplainedPaths
    }

    /// Decodes current results and results created before structured analyses were introduced.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        id = try container.decode(UUID.self, forKey: .id)
        scanResultID = try container.decode(UUID.self, forKey: .scanResultID)
        generatedAt = try container.decode(Date.self, forKey: .generatedAt)
        analyses =
            try container.decodeIfPresent(
                [IntelligenceAnalysis].self,
                forKey: .analyses
            ) ?? []
        explanations = try container.decode([Explanation].self, forKey: .explanations)
        recommendations = try container.decode(
            [Recommendation].self,
            forKey: .recommendations
        )
        unexplainedPaths = try container.decode([String].self, forKey: .unexplainedPaths)
    }

    /// Encodes the aggregate result and its structured per-node analyses.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(id, forKey: .id)
        try container.encode(scanResultID, forKey: .scanResultID)
        try container.encode(generatedAt, forKey: .generatedAt)
        try container.encode(analyses, forKey: .analyses)
        try container.encode(explanations, forKey: .explanations)
        try container.encode(recommendations, forKey: .recommendations)
        try container.encode(unexplainedPaths, forKey: .unexplainedPaths)
    }
}
