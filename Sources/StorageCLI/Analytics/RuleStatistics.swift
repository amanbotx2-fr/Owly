/// Immutable match frequency for one authoritative rule.
struct RuleMatchStatistics: Equatable, Sendable {
    /// The stable identifier supplied by rule metadata.
    let ruleIdentifier: String

    /// The number of nodes resolved to the rule.
    let matchCount: UInt64
}

/// Immutable rule usage statistics for one completed analysis.
struct RuleStatistics: Equatable, Sendable {
    /// The number of distinct authoritative rules represented by the analysis.
    let matchedRuleCount: UInt64

    /// The total number of authoritative node-to-rule resolutions.
    let totalMatchCount: UInt64

    /// Most frequent rules ordered by match count, then stable identifier.
    let mostCommonRules: [RuleMatchStatistics]
}
