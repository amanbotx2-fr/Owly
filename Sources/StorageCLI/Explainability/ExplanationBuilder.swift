import StorageCore

/// Builds immutable explanations from completed intelligence without performing new analysis.
struct ExplanationBuilder: Sendable {
    private static let unknownReason = "No matching rule found."
    private static let unknownRationale =
        "No recommendation is available without rule metadata."

    /// Builds an explanation for exactly the requested scan root.
    func buildRequestedExplanation(
        from analysis: StorageAnalysis
    ) -> RecommendationExplanation {
        let root = analysis.scanResult.root
        guard
            let rootAnalysis = analysis.intelligenceResult.analyses.first(where: {
                $0.nodeIdentifier == root.id && $0.matchedPath == root.path
            })
        else {
            return unknownExplanation(path: root.path)
        }

        return build(from: rootAnalysis)
    }

    /// Builds explanations in the intelligence result's existing deterministic order.
    func buildAll(from analysis: StorageAnalysis) -> [RecommendationExplanation] {
        analysis.intelligenceResult.analyses.map(build)
    }

    private func build(
        from analysis: IntelligenceAnalysis
    ) -> RecommendationExplanation {
        let recommendation = analysis.recommendations.first
        let rationale =
            recommendation?.removalImpact
            ?? analysis.explanation.cleanupStrategy
            ?? analysis.explanation.summary
        let rule = analysis.matchedRule

        return RecommendationExplanation(
            application: rule.application,
            matchedRuleIdentifier: rule.id,
            ruleSource: rule.source,
            ruleSourceIdentifier: rule.sourceIdentifier,
            displayName: rule.displayName,
            matchedPath: analysis.matchedPath,
            recommendation: recommendation?.kind,
            risk: analysis.riskLevel,
            confidence: analysis.confidence,
            reason: rule.description,
            rationale: rationale,
            estimatedRecoveryBytes: analysis.estimatedRecoverableBytes,
            ownership: analysis.ownership.owner,
            category: analysis.category,
            safeToDelete: analysis.safeToDelete,
            purpose: analysis.explanation.purpose,
            ruleVersion: rule.version,
            ruleAuthor: rule.author
        )
    }

    private func unknownExplanation(path: String) -> RecommendationExplanation {
        RecommendationExplanation(
            application: nil,
            matchedRuleIdentifier: nil,
            ruleSource: nil,
            ruleSourceIdentifier: nil,
            displayName: nil,
            matchedPath: path,
            recommendation: nil,
            risk: nil,
            confidence: nil,
            reason: Self.unknownReason,
            rationale: Self.unknownRationale,
            estimatedRecoveryBytes: nil,
            ownership: nil,
            category: nil,
            safeToDelete: nil,
            purpose: nil,
            ruleVersion: nil,
            ruleAuthor: nil
        )
    }
}
