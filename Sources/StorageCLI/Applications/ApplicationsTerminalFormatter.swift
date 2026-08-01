import StorageCore

/// Renders application attribution without calculating or changing its summaries.
struct ApplicationsTerminalFormatter: Sendable {
    func render(
        _ output: ApplicationsCommandOutput,
        verbosity: Verbosity,
        explanations: [RecommendationExplanation]
    ) -> String {
        if verbosity == .quiet {
            return quietOutput(output)
        }
        if output.query != nil {
            return detailOutput(output, explanations: explanations)
        }
        return listOutput(output, verbosity: verbosity)
    }

    private func listOutput(
        _ output: ApplicationsCommandOutput,
        verbosity: Verbosity
    ) -> String {
        guard !output.applications.isEmpty else {
            return TerminalLayout.document(
                title: "Applications",
                lead: "ℹ No applications detected.",
                sections: [scanSection(output)]
            )
        }

        var sections = [scanSection(output)]
        sections.append(
            contentsOf: output.applications.map { application in
                var rows: [(String, String)] = [
                    ("Total storage", CLIValueFormatter.bytes(application.totalBytes)),
                    ("Recoverable", CLIValueFormatter.bytes(application.recoverableBytes)),
                    ("Coverage", CLIValueFormatter.percent(application.coveragePercentage)),
                ]
                if verbosity == .verbose {
                    rows.append(
                        contentsOf: [
                            ("Matched nodes", CLIValueFormatter.count(application.matchedNodes)),
                            (
                                "Matched rules",
                                CLIValueFormatter.count(application.matchedRules.count)
                            ),
                        ]
                    )
                }
                return TerminalLayout.section(application.name, rows: rows)
            })
        if output.unattributedNodes > 0 {
            sections.append(
                TerminalLayout.section(
                    "Unattributed Storage",
                    rows: [
                        ("Logical size", CLIValueFormatter.bytes(output.unattributedBytes)),
                        ("Nodes", CLIValueFormatter.count(output.unattributedNodes)),
                    ]
                )
            )
        }
        return TerminalLayout.document(
            title: "Applications",
            lead: "✓ Applications detected",
            sections: sections
        )
    }

    private func detailOutput(
        _ output: ApplicationsCommandOutput,
        explanations: [RecommendationExplanation]
    ) -> String {
        guard let application = output.applications.first else {
            return TerminalLayout.document(
                title: "Applications",
                lead: "ℹ No application matched '\(output.query ?? "")'.",
                sections: [scanSection(output)]
            )
        }

        let summary = TerminalLayout.section(
            "Storage Summary",
            rows: [
                ("Total", CLIValueFormatter.bytes(application.totalBytes)),
                ("Recoverable", CLIValueFormatter.bytes(application.recoverableBytes)),
                ("Safe", CLIValueFormatter.bytes(application.safeBytes)),
                ("Review", CLIValueFormatter.bytes(application.reviewBytes)),
                ("Keep", CLIValueFormatter.bytes(application.keepBytes)),
                ("Unknown", CLIValueFormatter.bytes(application.unknownBytes)),
                ("Coverage", CLIValueFormatter.percent(application.coveragePercentage)),
                ("Matched nodes", CLIValueFormatter.count(application.matchedNodes)),
            ]
        )
        let categories =
            application.storageCategories.isEmpty
            ? TerminalLayout.section("Breakdown", lines: ["None"])
            : TerminalLayout.section(
                "Breakdown",
                rows: application.storageCategories.map {
                    ($0.name, CLIValueFormatter.bytes($0.logicalBytes))
                }
            )
        let rules = TerminalLayout.section(
            "Rules",
            lines: application.matchedRules.isEmpty ? ["None"] : application.matchedRules
        )
        let output = TerminalLayout.document(
            title: "Applications",
            lead: application.name,
            sections: [scanSection(output), summary, categories, rules]
        )
        guard !explanations.isEmpty else {
            return output
        }
        return [
            output,
            ExplanationFormatter().renderForScan(explanations),
        ].joined(separator: "\n\n")
    }

    private func quietOutput(_ output: ApplicationsCommandOutput) -> String {
        guard let query = output.query else {
            let recoverable = output.applications.reduce(into: UInt64(0)) {
                $0 = addingWithoutOverflow($0, $1.recoverableBytes)
            }
            return "applications=\(output.detectedApplications) "
                + "attributed=\(CLIValueFormatter.bytes(attributedBytes(output))) "
                + "recoverable=\(CLIValueFormatter.bytes(recoverable))"
        }
        guard let application = output.applications.first else {
            return "application=none query=\(query)"
        }
        return "application=\(application.id) "
            + "total=\(CLIValueFormatter.bytes(application.totalBytes)) "
            + "recoverable=\(CLIValueFormatter.bytes(application.recoverableBytes)) "
            + "coverage=\(CLIValueFormatter.percent(application.coveragePercentage))"
    }

    private func scanSection(_ output: ApplicationsCommandOutput) -> [String] {
        TerminalLayout.section(
            "Analysis",
            rows: [
                ("Root", output.rootPath),
                ("Applications", CLIValueFormatter.count(output.detectedApplications)),
            ]
        )
    }

    private func attributedBytes(_ output: ApplicationsCommandOutput) -> UInt64 {
        output.applications.reduce(into: UInt64(0)) {
            $0 = addingWithoutOverflow($0, $1.totalBytes)
        }
    }

    private func addingWithoutOverflow(_ first: UInt64, _ second: UInt64) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}
