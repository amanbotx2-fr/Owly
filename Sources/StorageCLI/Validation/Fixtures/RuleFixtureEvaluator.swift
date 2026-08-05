import StorageCore

/// Evaluates one valid fixture against one immutable production registry.
struct RuleFixtureEvaluator: Sendable {
    private let ruleResolver = RuleResolver()
    private let conflictResolver = RuleConflictResolver()
    private let intelligenceAnalyzer = IntelligenceAnalyzer()
    private let explanationBuilder = ExplanationBuilder()
    private let nodeFactory = RuleFixtureNodeFactory()
    private let expectationVerifier = RuleFixtureExpectationVerifier()

    func evaluate(
        _ indexedFixture: IndexedRuleFixture,
        validationDiagnostics: [RuleFixtureDiagnostic],
        registry: RuleRegistry?
    ) throws -> RuleFixtureCaseResult {
        if !validationDiagnostics.isEmpty {
            return result(
                indexedFixture,
                status: .failed,
                diagnostics: validationDiagnostics
            )
        }
        if let skipReason = indexedFixture.fixture.skip {
            return result(indexedFixture, status: .skipped, skipReason: skipReason)
        }
        guard let registry else {
            return result(
                indexedFixture,
                status: .skipped,
                skipReason: "Rule validation failed; the fixture was not executed."
            )
        }
        return try evaluate(indexedFixture, registry: registry)
    }

    private func evaluate(
        _ indexedFixture: IndexedRuleFixture,
        registry: RuleRegistry
    ) throws -> RuleFixtureCaseResult {
        let node = nodeFactory.makeNode(for: indexedFixture.fixture)
        let matches = ruleResolver.resolve(
            tree: Tree(root: node),
            rules: registry.compiledRules
        )
        let resolution = try conflictResolver.resolve(
            matches: matches,
            rules: registry.compiledRules
        ).first

        return indexedFixture.fixture.expect.matches
            ? try matchingResult(indexedFixture, node: node, resolution: resolution)
            : noMatchResult(indexedFixture, resolution: resolution)
    }

    private func noMatchResult(
        _ indexedFixture: IndexedRuleFixture,
        resolution: RuleResolution?
    ) -> RuleFixtureCaseResult {
        guard let resolution else {
            return result(indexedFixture, status: .passed)
        }
        return result(
            indexedFixture,
            status: .failed,
            winningRule: resolution.resolvedRuleIdentifier,
            diagnostics: [
                mismatch(
                    indexedFixture,
                    code: .expectedNoMatch,
                    message: "Expected no matching rule, but a rule won precedence.",
                    expected: "no-match",
                    actual: resolution.resolvedRuleIdentifier
                )
            ]
        )
    }

    private func matchingResult(
        _ indexedFixture: IndexedRuleFixture,
        node: ScanNode,
        resolution: RuleResolution?
    ) throws -> RuleFixtureCaseResult {
        guard let resolution else {
            return result(
                indexedFixture,
                status: .failed,
                diagnostics: [
                    mismatch(
                        indexedFixture,
                        code: .expectedMatch,
                        message:
                            "Expected a matching rule, but no rule matched the candidate path.",
                        expected: indexedFixture.fixture.expect.winningRule,
                        actual: "no-match"
                    )
                ]
            )
        }

        let analysis = try intelligenceAnalyzer.analyze(node: node, resolution: resolution)
        let explanation = explanationBuilder.build(from: analysis)
        let diagnostics = expectationVerifier.diagnostics(
            indexedFixture,
            resolution: resolution,
            analysis: analysis,
            explanation: explanation
        )
        return result(
            indexedFixture,
            status: diagnostics.isEmpty ? .passed : .failed,
            winningRule: resolution.resolvedRuleIdentifier,
            diagnostics: diagnostics
        )
    }

    private func result(
        _ indexedFixture: IndexedRuleFixture,
        status: RuleFixtureStatus,
        winningRule: String? = nil,
        diagnostics: [RuleFixtureDiagnostic] = [],
        skipReason: String? = nil
    ) -> RuleFixtureCaseResult {
        RuleFixtureCaseResult(
            file: indexedFixture.file,
            index: indexedFixture.index,
            name: indexedFixture.fixture.name,
            path: indexedFixture.fixture.path,
            status: status,
            winningRule: winningRule,
            diagnostics: diagnostics,
            skipReason: skipReason
        )
    }

    private func mismatch(
        _ indexedFixture: IndexedRuleFixture,
        code: RuleFixtureDiagnosticCode,
        message: String,
        expected: String?,
        actual: String?
    ) -> RuleFixtureDiagnostic {
        RuleFixtureDiagnostic(
            file: indexedFixture.file,
            fixtureIndex: indexedFixture.index,
            fixtureName: indexedFixture.fixture.name,
            path: indexedFixture.fixture.path,
            code: code,
            message: message,
            expected: expected,
            actual: actual
        )
    }

}
