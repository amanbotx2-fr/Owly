import Foundation
import StorageCore

/// Renders Rule Authoring Toolkit output without changing existing CLI presentation.
struct RuleAuthoringFormatter: Sendable {
    func format(
        _ output: RuleAuthoringCommandOutput,
        verbose: Bool
    ) -> String {
        switch output.action {
        case "rule-template", "manifest-template":
            return template(output)
        case "create-pack":
            return createdPack(output)
        case "explain-rule":
            return explanation(output, verbose: verbose)
        default:
            return validation(output, verbose: verbose)
        }
    }

    private func template(_ output: RuleAuthoringCommandOutput) -> String {
        guard let artifact = output.artifacts.first else {
            return "Owly Rule Authoring\n✖ No template was generated."
        }
        guard output.target != nil else {
            return artifact.content
        }
        return TerminalLayout.document(
            title: "Rule Authoring",
            lead: "✓ Template created",
            sections: [
                TerminalLayout.section(
                    "Artifact",
                    rows: [
                        ("Path", artifact.path),
                        ("Written", artifact.written ? "Yes" : "No"),
                    ])
            ]
        )
    }

    private func createdPack(_ output: RuleAuthoringCommandOutput) -> String {
        let lead = output.dryRun ? "ℹ Dry run; no files written" : "✓ Rule Pack created"
        return TerminalLayout.document(
            title: "Rule Pack Template",
            lead: lead,
            sections: [
                TerminalLayout.section(
                    "Destination",
                    rows: [
                        ("Path", output.target ?? "—"),
                        ("Artifacts", String(output.artifacts.count)),
                    ]),
                TerminalLayout.section(
                    "Files",
                    lines: output.artifacts.map { artifact in
                        "\(artifact.written ? "✓" : "•") \(artifact.path)"
                    }
                ),
                TerminalLayout.section(
                    "Next Steps",
                    lines: [
                        "Replace the example metadata and path with documented values.",
                        "Run 'owly author validate-pack \(output.target ?? "<pack>") --dry-run'.",
                    ]
                ),
            ]
        )
    }

    private func validation(
        _ output: RuleAuthoringCommandOutput,
        verbose: Bool
    ) -> String {
        guard let summary = output.summary else {
            return "Owly Rule Pack Validation\n✖ Validation did not produce a summary."
        }
        var sections = validationSummarySections(output, summary: summary)
        if !output.diagnostics.isEmpty {
            sections.append(
                TerminalLayout.section(
                    "Diagnostics",
                    lines: output.diagnostics.flatMap(diagnosticLines)
                )
            )
        }
        if !output.fixtures.isEmpty {
            sections.append(
                TerminalLayout.section(
                    "Fixtures",
                    lines: output.fixtures.map(fixtureLine)
                )
            )
        }
        if verbose, !output.rules.isEmpty {
            sections.append(
                TerminalLayout.section(
                    "Loaded Rules",
                    lines: output.rules.flatMap(ruleLines)
                )
            )
        }
        if !output.previews.isEmpty {
            sections.append(contentsOf: output.previews.map(previewSection))
        }
        return TerminalLayout.document(
            title: "Rule Pack Validation",
            lead: output.success ? "✓ Validation successful" : "✖ Validation failed",
            sections: sections
        )
    }

    private func validationSummarySections(
        _ output: RuleAuthoringCommandOutput,
        summary: RuleAuthoringSummaryOutput
    ) -> [[String]] {
        [
            TerminalLayout.section(
                "Pack",
                rows: [
                    ("Identifier", summary.packIdentifier ?? "Unavailable"),
                    ("Name", summary.packName ?? "Unavailable"),
                    ("Version", summary.packVersion ?? "Unavailable"),
                    ("Status", summary.status.capitalized),
                    ("Path", output.target ?? "—"),
                    ("Mode", output.dryRun ? "Dry run" : "Read-only validation"),
                ]
            ),
            TerminalLayout.section(
                "Statistics",
                rows: [
                    ("Rule files", String(summary.ruleFiles)),
                    ("Rules", String(summary.rules)),
                    ("Patterns", String(summary.patterns)),
                    ("Fixture files", String(summary.fixtureFiles)),
                    ("Fixtures", String(summary.fixtureCases)),
                    ("Passed", String(summary.passed)),
                    ("Failed", String(summary.failed)),
                    ("Skipped", String(summary.skipped)),
                    ("Errors", String(summary.errors)),
                    ("Warnings", String(summary.warnings)),
                    ("Information", String(summary.information)),
                ]
            ),
        ]
    }

    private func explanation(
        _ output: RuleAuthoringCommandOutput,
        verbose: Bool
    ) -> String {
        var sections: [[String]] = []
        if let summary = output.summary {
            sections.append(
                TerminalLayout.section(
                    "Pack",
                    rows: [
                        ("Identifier", summary.packIdentifier ?? "Unavailable"),
                        ("Status", summary.status.capitalized),
                    ])
            )
        }
        sections.append(contentsOf: output.previews.map(previewSection))
        if verbose, !output.diagnostics.isEmpty {
            sections.append(
                TerminalLayout.section(
                    "Diagnostics",
                    lines: output.diagnostics.flatMap(diagnosticLines)
                )
            )
        }
        return TerminalLayout.document(
            title: "Rule Explanation Preview",
            lead: output.success ? "✓ Production preview complete" : "✖ Preview unavailable",
            sections: sections
        )
    }

    private func previewSection(_ preview: RuleAuthoringPreviewOutput) -> [String] {
        var lines = TerminalLayout.section(
            "Candidate",
            rows: [
                ("Path", preview.path),
                ("Winning rule", preview.winningRule ?? "No match"),
                ("Recommendation", preview.recommendation ?? "No recommendation"),
                ("Risk", preview.risk ?? "Unknown"),
                (
                    "Confidence",
                    preview.confidence.map { String(format: "%.0f%%", $0 * 100) } ?? "—"
                ),
                ("Provenance", preview.provenance ?? "—"),
            ])
        lines.append("  Reason  \(preview.reason)")
        lines.append("  Why     \(preview.rationale)")
        if !preview.matches.isEmpty {
            lines.append("  Matches")
            lines.append(
                contentsOf: preview.matches.map { match in
                    let marker = match.selected ? "✓" : "•"
                    return
                        "    \(marker) \(match.ruleIdentifier)[\(match.patternIndex)] "
                        + "\(match.patternKind): \(match.pattern)"
                }
            )
        }
        return lines
    }

    private func diagnosticLines(_ diagnostic: RuleAuthoringDiagnosticOutput) -> [String] {
        let marker: String
        switch diagnostic.severity {
        case .error: marker = "✖"
        case .warning: marker = "⚠"
        case .info: marker = "ℹ"
        }
        let rule = diagnostic.ruleIdentifier.map { " [\($0)]" } ?? ""
        let line = diagnostic.line.map { ":\($0)" } ?? ""
        return [
            "\(marker) \(diagnostic.code) — \(diagnostic.file)\(line)\(rule)",
            "  \(diagnostic.message)",
            "  Next: \(diagnostic.suggestion)",
        ]
    }

    private func fixtureLine(_ fixture: RuleFixtureCaseOutput) -> String {
        let marker: String
        switch fixture.status {
        case "passed": marker = "✓"
        case "skipped": marker = "⚠"
        default: marker = "✖"
        }
        let name = fixture.name ?? "fixture \(fixture.index)"
        return "\(marker) \(fixture.file)#\(fixture.index) \(name)"
    }

    private func ruleLines(_ rule: RuleAuthoringRuleOutput) -> [String] {
        ["\(rule.identifier) — \(rule.displayName)"]
            + rule.patterns.map { "  • \($0)" }
    }
}
