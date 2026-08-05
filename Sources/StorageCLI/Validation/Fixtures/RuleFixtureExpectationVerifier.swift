import StorageCore

/// Compares declared expectations with production intelligence values in a fixed field order.
struct RuleFixtureExpectationVerifier: Sendable {
    func diagnostics(
        _ indexedFixture: IndexedRuleFixture,
        resolution: RuleResolution,
        analysis: IntelligenceAnalysis,
        explanation: RecommendationExplanation
    ) -> [RuleFixtureDiagnostic] {
        var diagnostics = basicDiagnostics(
            indexedFixture,
            resolution: resolution,
            analysis: analysis
        )
        diagnostics.append(contentsOf: confidenceDiagnostics(indexedFixture, analysis: analysis))
        diagnostics.append(contentsOf: provenanceDiagnostics(indexedFixture, analysis: analysis))
        diagnostics.append(
            contentsOf: explanationDiagnostics(
                indexedFixture,
                explanation: explanation
            )
        )
        return diagnostics
    }

    private func basicDiagnostics(
        _ indexedFixture: IndexedRuleFixture,
        resolution: RuleResolution,
        analysis: IntelligenceAnalysis
    ) -> [RuleFixtureDiagnostic] {
        let expectation = indexedFixture.fixture.expect
        let comparisons = [
            RuleFixtureComparison(
                code: .winningRuleMismatch,
                label: "winning rule",
                expected: expectation.winningRule,
                actual: resolution.resolvedRuleIdentifier
            ),
            RuleFixtureComparison(
                code: .patternKindMismatch,
                label: "pattern kind",
                expected: expectation.patternKind?.rawValue,
                actual: resolution.originatingPattern.kind.rawValue
            ),
            RuleFixtureComparison(
                code: .categoryMismatch,
                label: "category",
                expected: expectation.category?.rawValue,
                actual: analysis.category.rawValue
            ),
            RuleFixtureComparison(
                code: .recommendationMismatch,
                label: "recommendation",
                expected: expectation.recommendation?.rawValue,
                actual: analysis.recommendations.first?.kind.rawValue
            ),
            RuleFixtureComparison(
                code: .riskMismatch,
                label: "risk",
                expected: expectation.risk?.rawValue,
                actual: analysis.riskLevel.rawValue
            ),
        ]
        return comparisonDiagnostics(comparisons, fixture: indexedFixture)
    }

    private func confidenceDiagnostics(
        _ indexedFixture: IndexedRuleFixture,
        analysis: IntelligenceAnalysis
    ) -> [RuleFixtureDiagnostic] {
        guard let expected = indexedFixture.fixture.expect.confidence else {
            return []
        }
        guard expected != analysis.confidence else {
            return []
        }
        return [
            mismatch(
                indexedFixture,
                code: .confidenceMismatch,
                message: "Expected confidence did not match production rule metadata.",
                expected: String(expected),
                actual: String(analysis.confidence)
            )
        ]
    }

    private func provenanceDiagnostics(
        _ indexedFixture: IndexedRuleFixture,
        analysis: IntelligenceAnalysis
    ) -> [RuleFixtureDiagnostic] {
        guard let expectation = indexedFixture.fixture.expect.provenance else {
            return []
        }
        let expected = provenance(
            source: expectation.source,
            identifier: expectation.identifier
        )
        let actual = provenance(
            source: analysis.matchedRule.source,
            identifier: analysis.matchedRule.sourceIdentifier
        )
        guard expected != actual else {
            return []
        }
        return [
            mismatch(
                indexedFixture,
                code: .provenanceMismatch,
                message: "Expected provenance did not match the runtime registry source.",
                expected: expected,
                actual: actual
            )
        ]
    }

    private func explanationDiagnostics(
        _ indexedFixture: IndexedRuleFixture,
        explanation: RecommendationExplanation
    ) -> [RuleFixtureDiagnostic] {
        guard let expectation = indexedFixture.fixture.expect.explanation else {
            return []
        }
        let comparisons = [
            RuleFixtureComparison(
                code: .explanationMismatch,
                label: "explanation reason",
                expected: expectation.reason,
                actual: explanation.reason
            ),
            RuleFixtureComparison(
                code: .explanationMismatch,
                label: "explanation rationale",
                expected: expectation.rationale,
                actual: explanation.rationale
            ),
            RuleFixtureComparison(
                code: .explanationMismatch,
                label: "explanation purpose",
                expected: expectation.purpose,
                actual: explanation.purpose
            ),
        ]
        return comparisonDiagnostics(comparisons, fixture: indexedFixture)
    }

    private func comparisonDiagnostics(
        _ comparisons: [RuleFixtureComparison],
        fixture: IndexedRuleFixture
    ) -> [RuleFixtureDiagnostic] {
        comparisons.compactMap { comparison in
            guard let expected = comparison.expected, expected != comparison.actual else {
                return nil
            }
            return mismatch(
                fixture,
                code: comparison.code,
                message: "Expected \(comparison.label) did not match production output.",
                expected: expected,
                actual: comparison.actual ?? "unavailable"
            )
        }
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

    private func provenance(source: RuleSource, identifier: String?) -> String {
        identifier.map { "\(source.rawValue):\($0)" } ?? source.rawValue
    }
}

private struct RuleFixtureComparison {
    let code: RuleFixtureDiagnosticCode
    let label: String
    let expected: String?
    let actual: String?
}
