import StorageCore

/// Renders deterministic, terminal-only analytics after the existing scan report.
struct AnalyticsFormatter: Sendable {
    func render(_ analytics: StorageAnalytics) -> String {
        var sections = [
            applicationsSection(analytics.detectedApplications),
            recognitionSection(analytics),
            recommendationSection(analytics.recommendations),
            largestApplicationsSection(analytics.largestApplications),
            mostCommonRulesSection(analytics.rules.mostCommonRules),
        ]
        if let report = analytics.ruleRuntimeReport, report.hasExternalActivity {
            sections.append(ruleSourcesSection(report))
            if !report.diagnostics.isEmpty {
                sections.append(ruleDiagnosticsSection(report.diagnostics))
            }
        }
        return TerminalLayout.document(
            title: "Storage Intelligence Summary",
            sections: sections
        )
    }

    private func applicationsSection(_ applications: [String]) -> [String] {
        TerminalLayout.section(
            "Applications Detected",
            lines: applications.isEmpty ? ["None"] : applications
        )
    }

    private func recognitionSection(_ analytics: StorageAnalytics) -> [String] {
        TerminalLayout.section(
            "Recognition",
            rows: [
                (
                    "Recognized applications",
                    CLIValueFormatter.count(analytics.detectedApplications.count)
                ),
                (
                    "Matched rules",
                    CLIValueFormatter.count(analytics.rules.matchedRuleCount)
                ),
                (
                    "Rule matches",
                    CLIValueFormatter.count(analytics.rules.totalMatchCount)
                ),
                (
                    "Recognized nodes",
                    CLIValueFormatter.count(analytics.coverage.recognizedNodes)
                ),
                (
                    "Unknown nodes",
                    CLIValueFormatter.count(analytics.coverage.unknownNodes)
                ),
                (
                    "Coverage",
                    CLIValueFormatter.percent(analytics.coverage.percentage)
                ),
            ]
        )
    }

    private func recommendationSection(
        _ recommendations: RecommendationStatistics
    ) -> [String] {
        TerminalLayout.section(
            "Recommendation Summary",
            rows: [
                ("Safe", CLIValueFormatter.bytes(recommendations.safeBytes)),
                ("Review", CLIValueFormatter.bytes(recommendations.reviewBytes)),
                ("Keep", CLIValueFormatter.bytes(recommendations.keepBytes)),
                ("Unknown", CLIValueFormatter.bytes(recommendations.unknownBytes)),
            ]
        )
    }

    private func largestApplicationsSection(
        _ applications: [ApplicationStatistics]
    ) -> [String] {
        guard !applications.isEmpty else {
            return TerminalLayout.section(
                "Top Applications by Storage",
                lines: ["None"]
            )
        }

        return TerminalLayout.section(
            "Top Applications by Storage",
            rows: applications.map {
                ($0.application, CLIValueFormatter.bytes($0.logicalBytes))
            }
        )
    }

    private func mostCommonRulesSection(
        _ rules: [RuleMatchStatistics]
    ) -> [String] {
        guard !rules.isEmpty else {
            return TerminalLayout.section(
                "Most Common Rule Matches",
                lines: ["None"]
            )
        }

        return TerminalLayout.section(
            "Most Common Rule Matches",
            rows: rules.map {
                (
                    $0.ruleIdentifier,
                    matchDescription($0.matchCount)
                )
            }
        )
    }

    private func matchDescription(_ count: UInt64) -> String {
        "\(CLIValueFormatter.count(count)) \(count == 1 ? "match" : "matches")"
    }

    private func ruleSourcesSection(_ report: RuleRuntimeReport) -> [String] {
        let packReport = report.packReport
        return TerminalLayout.section(
            "Rule Sources",
            rows: [
                ("Built-in rules", CLIValueFormatter.count(report.builtInRuleCount)),
                ("Rule packs", CLIValueFormatter.count(packReport?.compatiblePackCount ?? 0)),
                ("Pack rules", CLIValueFormatter.count(packReport?.packRuleCount ?? 0)),
                ("Custom rules", CLIValueFormatter.count(report.customRuleCount)),
                ("Overrides", CLIValueFormatter.count(report.overrideCount)),
                ("Disabled", CLIValueFormatter.count(report.disabledCount)),
            ]
        )
    }

    private func ruleDiagnosticsSection(
        _ diagnostics: [CustomRuleDiagnostic]
    ) -> [String] {
        TerminalLayout.section(
            "Custom Rule Warnings",
            lines: diagnostics.map { diagnostic in
                let location = diagnostic.line.map { ":\($0)" } ?? ""
                return "\(diagnostic.file)\(location): \(diagnostic.reason)"
            }
        )
    }
}
