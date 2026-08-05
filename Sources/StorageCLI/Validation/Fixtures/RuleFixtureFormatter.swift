import Foundation
import StorageCore

/// Formats fixture results without changing their deterministic ordering.
struct RuleFixtureFormatter: Sendable {
    func format(
        _ output: RuleFixtureCommandOutput,
        elapsed: TimeInterval
    ) -> String {
        var sections: [[String]] = [
            TerminalLayout.section(
                "Target",
                lines: [NSString(string: output.target).abbreviatingWithTildeInPath]
            ),
            TerminalLayout.section(
                "Rules",
                rows: [
                    ("Rule files", CLIValueFormatter.count(output.ruleFiles)),
                    ("Loaded rules", CLIValueFormatter.count(output.loadedRules)),
                    ("Fixture files", CLIValueFormatter.count(output.fixtureFiles.count)),
                ]
            ),
            fixtureSection(output.results),
        ]
        let diagnostics = output.diagnostics + output.results.flatMap(\.diagnostics)
        if !diagnostics.isEmpty {
            sections.append(diagnosticSection(diagnostics))
        }
        sections.append(
            TerminalLayout.section(
                "Summary",
                rows: [
                    ("Fixtures", CLIValueFormatter.count(output.fixtures)),
                    ("Passed", CLIValueFormatter.count(output.passed)),
                    ("Failed", CLIValueFormatter.count(output.failed)),
                    ("Skipped", CLIValueFormatter.count(output.skipped)),
                    ("Elapsed", CLIValueFormatter.duration(elapsed)),
                    (
                        "Result",
                        output.success
                            ? "Fixture validation successful."
                            : "Fixture validation failed."
                    ),
                ]
            )
        )
        return TerminalLayout.document(
            title: "Rule Fixture Validation",
            sections: sections
        )
    }

    private func fixtureSection(_ results: [RuleFixtureCaseOutput]) -> [String] {
        guard !results.isEmpty else {
            return TerminalLayout.section(
                "Fixtures",
                lines: ["No fixture cases found."]
            )
        }

        var lines = ["Fixtures"]
        for result in results {
            let symbol =
                switch result.status {
                case RuleFixtureStatus.passed.rawValue: "✓"
                case RuleFixtureStatus.failed.rawValue: "✖"
                default: "ℹ"
                }
            let label = result.name ?? "Fixture \(result.index + 1)"
            lines.append("\(symbol) \(label)")
            lines.append("  \(result.path)")
            if let winningRule = result.winningRule {
                lines.append("  Winning rule  \(winningRule)")
            }
            if let skipReason = result.skipReason {
                lines.append("  Skipped       \(skipReason)")
            }
        }
        return lines
    }

    private func diagnosticSection(
        _ diagnostics: [RuleFixtureDiagnosticOutput]
    ) -> [String] {
        var lines = ["Diagnostics"]
        for diagnostic in diagnostics {
            let symbol =
                switch diagnostic.severity {
                case .error: "✖"
                case .warning: "⚠"
                case .info: "ℹ"
                }
            let fixture = diagnostic.fixtureIndex.map { "#\($0 + 1)" } ?? ""
            let name = diagnostic.fixtureName.map { " [\($0)]" } ?? ""
            lines.append(
                "\(symbol) \(diagnostic.file)\(fixture)\(name): \(diagnostic.message)"
            )
            if let expected = diagnostic.expected {
                lines.append("  Expected  \(expected)")
            }
            if let actual = diagnostic.actual {
                lines.append("  Actual    \(actual)")
            }
        }
        return lines
    }
}
