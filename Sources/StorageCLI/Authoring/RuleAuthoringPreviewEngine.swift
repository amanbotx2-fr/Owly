import StorageCore

/// Evaluates synthetic paths through the production matching and intelligence pipeline.
struct RuleAuthoringPreviewEngine: Sendable {
    private let ruleResolver = RuleResolver()
    private let conflictResolver = RuleConflictResolver()
    private let intelligenceAnalyzer = IntelligenceAnalyzer()
    private let explanationBuilder = ExplanationBuilder()
    private let nodeFactory = RuleFixtureNodeFactory()

    func preview(
        path: String,
        registry: RuleRegistry,
        logicalSizeBytes: UInt64 = 0
    ) throws -> RuleAuthoringPreviewOutput {
        let node = nodeFactory.makeFolderNode(
            path: path,
            logicalSizeBytes: logicalSizeBytes
        )
        let matches = ruleResolver.resolve(
            tree: Tree(root: node),
            rules: registry.compiledRules
        )
        let resolution = try conflictResolver.resolve(
            matches: matches,
            rules: registry.compiledRules
        ).first
        let matchOutputs = matchOutputs(matches, resolution: resolution)

        guard let resolution else {
            return unmatched(path: path, matches: matchOutputs)
        }

        let analysis = try intelligenceAnalyzer.analyze(node: node, resolution: resolution)
        let explanation = explanationBuilder.build(from: analysis)
        return RuleAuthoringPreviewOutput(
            path: path,
            winningRule: resolution.resolvedRuleIdentifier,
            matches: matchOutputs,
            recommendation: analysis.recommendations.first?.kind.rawValue,
            risk: analysis.riskLevel.rawValue,
            confidence: analysis.confidence,
            provenance: provenance(
                source: analysis.matchedRule.source,
                identifier: analysis.matchedRule.sourceIdentifier
            ),
            reason: explanation.reason,
            rationale: explanation.rationale
        )
    }

    private func matchOutputs(
        _ matches: [RuleMatch],
        resolution: RuleResolution?
    ) -> [RuleAuthoringMatchOutput] {
        let winningRule = resolution?.resolvedRuleIdentifier
        return matches.map { match in
            RuleAuthoringMatchOutput(
                ruleIdentifier: match.ruleIdentifier,
                patternIndex: match.patternIndex,
                pattern: match.matchedPattern.original,
                patternKind: match.matchedPattern.kind.rawValue,
                selected: match.ruleIdentifier == winningRule
                    && match.matchedPattern == resolution?.originatingPattern
            )
        }
    }

    private func unmatched(
        path: String,
        matches: [RuleAuthoringMatchOutput]
    ) -> RuleAuthoringPreviewOutput {
        RuleAuthoringPreviewOutput(
            path: path,
            winningRule: nil,
            matches: matches,
            recommendation: nil,
            risk: nil,
            confidence: nil,
            provenance: nil,
            reason: "No matching rule found.",
            rationale: "No recommendation is available without rule metadata."
        )
    }

    private func provenance(source: RuleSource, identifier: String?) -> String {
        identifier.map { "\(source.rawValue):\($0)" } ?? source.rawValue
    }
}
