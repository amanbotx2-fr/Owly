import StorageCore

/// Immutable terminal analytics derived from one existing storage analysis.
struct StorageAnalytics: Equatable, Sendable {
    /// Unique rule-authored application names in first-recognition order.
    let detectedApplications: [String]

    /// Application totals ordered by logical bytes, then application name.
    let largestApplications: [ApplicationStatistics]

    /// Authoritative rule-resolution statistics.
    let rules: RuleStatistics

    /// Recognized and unknown node coverage.
    let coverage: CoverageStatistics

    /// Nonoverlapping logical bytes grouped by recommendation outcome.
    let recommendations: RecommendationStatistics

    /// Optional startup statistics for custom rule activity.
    let ruleRuntimeReport: RuleRuntimeReport?
}
