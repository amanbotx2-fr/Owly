import StorageCore

/// Immutable, human-facing evidence for one existing storage recommendation.
struct RecommendationExplanation: Equatable, Sendable {
    /// The application named by the authoritative rule.
    let application: String?

    /// The stable identifier of the authoritative rule.
    let matchedRuleIdentifier: String?

    /// The runtime registry source of the authoritative rule.
    let ruleSource: RuleSource?

    /// The supplying Rule Pack identifier, when the rule came from a pack.
    let ruleSourceIdentifier: String?

    /// The rule-authored display name for the recognized storage.
    let displayName: String?

    /// The exact analyzed path associated with the recommendation.
    let matchedPath: String

    /// The existing structured recommendation, or nil when the path is unknown.
    let recommendation: IntelligenceRecommendation.Kind?

    /// The existing rule-authored risk, or nil when the path is unknown.
    let risk: RiskLevel?

    /// The existing rule-authored confidence, or nil when the path is unknown.
    let confidence: Double?

    /// The concise description supplied by the authoritative rule.
    let reason: String

    /// The rule-authored cleanup impact supporting the recommendation.
    let rationale: String

    /// Existing estimated recoverable bytes, or nil when no rule matched.
    let estimatedRecoveryBytes: UInt64?

    /// Existing ownership metadata retained for terminal compatibility.
    let ownership: String?

    /// Existing category metadata retained for terminal compatibility.
    let category: RuleCategory?

    /// Existing deletion-safety metadata retained for terminal compatibility.
    let safeToDelete: Bool?

    /// The purpose declared by the authoritative rule.
    let purpose: String?

    /// The independent content version declared by the authoritative rule.
    let ruleVersion: String?

    /// The maintainer declared by the authoritative rule.
    let ruleAuthor: String?
}
