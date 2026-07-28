/// A concise deterministic explanation copied from resolved rule metadata.
public struct IntelligenceExplanation: Codable, Equatable, Hashable, Sendable {
    /// The rule-authored summary of the storage.
    public let summary: String

    /// The rule-authored purpose of the storage.
    public let purpose: String

    /// The rule-authored cleanup strategy, when one is present.
    public let cleanupStrategy: String?

    init(resolution: RuleResolution) {
        summary = resolution.ruleMetadata.explanation
        purpose = resolution.ruleMetadata.purpose
        cleanupStrategy = resolution.ruleMetadata.cleanupStrategy
    }
}
