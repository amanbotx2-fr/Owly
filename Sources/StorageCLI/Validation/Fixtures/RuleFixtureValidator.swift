import Foundation
import StorageCore

/// Validates fixture-only invariants before production evaluation begins.
struct RuleFixtureValidator: Sendable {
    func validate(_ indexedFixture: IndexedRuleFixture) -> [RuleFixtureDiagnostic] {
        var diagnostics = basicDiagnostics(indexedFixture)
        diagnostics.append(contentsOf: metadataDiagnostics(indexedFixture))
        diagnostics.append(contentsOf: expectationDiagnostics(indexedFixture))
        return diagnostics
    }

    private func basicDiagnostics(
        _ indexedFixture: IndexedRuleFixture
    ) -> [RuleFixtureDiagnostic] {
        let fixture = indexedFixture.fixture
        var diagnostics: [RuleFixtureDiagnostic] = []
        if fixture.path.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            diagnostics.append(
                diagnostic(indexedFixture, message: "Fixture path must not be empty.")
            )
        }
        let suppliedNameIsEmpty =
            fixture.name != nil
            && fixture.name?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false
        if suppliedNameIsEmpty {
            diagnostics.append(
                diagnostic(
                    indexedFixture,
                    message: "Fixture name must not be empty when supplied."
                )
            )
        }
        let suppliedSkipIsEmpty =
            fixture.skip?.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty == true
        if suppliedSkipIsEmpty {
            diagnostics.append(
                diagnostic(
                    indexedFixture,
                    message: "Fixture skip reason must not be empty."
                )
            )
        }
        return diagnostics
    }

    private func metadataDiagnostics(
        _ indexedFixture: IndexedRuleFixture
    ) -> [RuleFixtureDiagnostic] {
        guard
            let metadata = indexedFixture.fixture.metadata,
            metadata.kind == .file,
            metadata.fileCount != nil || metadata.folderCount != nil
        else {
            return []
        }
        return [
            diagnostic(
                indexedFixture,
                message: "File metadata cannot declare fileCount or folderCount."
            )
        ]
    }

    private func expectationDiagnostics(
        _ indexedFixture: IndexedRuleFixture
    ) -> [RuleFixtureDiagnostic] {
        let expectation = indexedFixture.fixture.expect
        var diagnostics = matchShapeDiagnostics(indexedFixture)
        if let confidence = expectation.confidence {
            let confidenceIsInvalid = !confidence.isFinite || !(0...1).contains(confidence)
            if confidenceIsInvalid {
                diagnostics.append(
                    expectationDiagnostic(
                        indexedFixture,
                        message: "Expected confidence must be between 0 and 1."
                    )
                )
            }
        }
        diagnostics.append(contentsOf: provenanceDiagnostics(indexedFixture))
        if let explanation = expectation.explanation {
            let isEmpty =
                explanation.reason == nil
                && explanation.rationale == nil
                && explanation.purpose == nil
            if isEmpty {
                diagnostics.append(
                    expectationDiagnostic(
                        indexedFixture,
                        message: "Expected explanation must declare at least one field."
                    )
                )
            }
        }
        return diagnostics
    }

    private func matchShapeDiagnostics(
        _ indexedFixture: IndexedRuleFixture
    ) -> [RuleFixtureDiagnostic] {
        let expectation = indexedFixture.fixture.expect
        if expectation.matches {
            let winner = expectation.winningRule?.trimmingCharacters(in: .whitespacesAndNewlines)
            return winner?.isEmpty == false
                ? []
                : [
                    expectationDiagnostic(
                        indexedFixture,
                        message: "A matching fixture must declare expect.winningRule."
                    )
                ]
        }
        guard hasMatchingFields(expectation) else {
            return []
        }
        return [
            expectationDiagnostic(
                indexedFixture,
                message: "A no-match fixture cannot declare matched-rule expectations."
            )
        ]
    }

    private func hasMatchingFields(_ expectation: RuleFixtureExpectation) -> Bool {
        expectation.winningRule != nil
            || expectation.patternKind != nil
            || expectation.category != nil
            || expectation.recommendation != nil
            || expectation.risk != nil
            || expectation.confidence != nil
            || expectation.provenance != nil
            || expectation.explanation != nil
    }

    private func provenanceDiagnostics(
        _ indexedFixture: IndexedRuleFixture
    ) -> [RuleFixtureDiagnostic] {
        guard let provenance = indexedFixture.fixture.expect.provenance else {
            return []
        }
        let identifier = provenance.identifier?.trimmingCharacters(in: .whitespacesAndNewlines)
        if provenance.source == .rulePack, identifier?.isEmpty != false {
            return [
                expectationDiagnostic(
                    indexedFixture,
                    message: "Rule Pack provenance requires a nonempty identifier."
                )
            ]
        }
        if provenance.source != .rulePack, provenance.identifier != nil {
            return [
                expectationDiagnostic(
                    indexedFixture,
                    message: "Only Rule Pack provenance may declare an identifier."
                )
            ]
        }
        return []
    }

    private func diagnostic(
        _ indexedFixture: IndexedRuleFixture,
        message: String
    ) -> RuleFixtureDiagnostic {
        makeDiagnostic(indexedFixture, code: .invalidFixture, message: message)
    }

    private func expectationDiagnostic(
        _ indexedFixture: IndexedRuleFixture,
        message: String
    ) -> RuleFixtureDiagnostic {
        makeDiagnostic(indexedFixture, code: .invalidExpectation, message: message)
    }

    private func makeDiagnostic(
        _ indexedFixture: IndexedRuleFixture,
        code: RuleFixtureDiagnosticCode,
        message: String
    ) -> RuleFixtureDiagnostic {
        RuleFixtureDiagnostic(
            file: indexedFixture.file,
            fixtureIndex: indexedFixture.index,
            fixtureName: indexedFixture.fixture.name,
            path: indexedFixture.fixture.path,
            code: code,
            message: message,
            expected: nil,
            actual: nil
        )
    }
}
