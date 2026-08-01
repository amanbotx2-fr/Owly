import StorageCore

/// Renders complete deterministic explanations for terminal users.
struct ExplanationFormatter: Sendable {
    private static let categoryTitles: [RuleCategory: String] = [
        .cache: "Cache",
        .buildArtifact: "Build Artifact",
        .applicationData: "Application Data",
        .developerTool: "Developer Tool",
        .downloads: "Downloads",
        .media: "Media",
        .logs: "Logs",
        .system: "System",
        .userData: "User Data",
        .other: "Other",
    ]

    private let recommendationFormatter = RecommendationFormatter()
    private let riskFormatter = RiskFormatter()
    private let confidenceFormatter = ConfidenceFormatter()

    func render(
        _ explanation: RecommendationExplanation,
        verbosity: Verbosity
    ) -> String {
        let output = normalOutput(explanation)
        guard verbosity == .verbose else {
            return output
        }

        let diagnostics = diagnosticsSection(explanation)
        guard !diagnostics.isEmpty else {
            return output
        }
        return [output, diagnostics.joined(separator: "\n")]
            .joined(separator: "\n\n")
    }

    /// Renders explanations beneath verbose scan recommendations in stable analysis order.
    func renderForScan(
        _ explanations: [RecommendationExplanation]
    ) -> String {
        guard !explanations.isEmpty else {
            return TerminalLayout.section(
                "Recommendation Explanations",
                lines: ["None"]
            ).joined(separator: "\n")
        }

        var lines = ["Recommendation Explanations"]
        for explanation in explanations {
            lines.append("")
            lines.append(explanation.displayName ?? "Unknown Storage")
            lines.append(
                contentsOf: TerminalLayout.alignedRows(
                    summaryRows(explanation, includesPath: true)
                )
            )
            lines.append("  Reason")
            lines.append("    \(explanation.reason)")
            lines.append("  Why")
            lines.append("    \(explanation.rationale)")
        }
        return lines.joined(separator: "\n")
    }

    private func normalOutput(
        _ explanation: RecommendationExplanation
    ) -> String {
        TerminalLayout.document(
            title: "Explain",
            lead: lead(for: explanation),
            sections: [
                TerminalLayout.section(
                    "Path",
                    rows: [
                        ("Matched path", explanation.matchedPath)
                    ]
                ),
                TerminalLayout.section(
                    explanation.displayName ?? "Classification",
                    rows: summaryRows(explanation)
                ),
                TerminalLayout.section(
                    "Reason",
                    lines: [explanation.reason]
                ),
                TerminalLayout.section(
                    "Why",
                    lines: [explanation.rationale]
                ),
            ]
        )
    }

    private func summaryRows(
        _ explanation: RecommendationExplanation,
        includesPath: Bool = false
    ) -> [(String, String)] {
        var rows: [(String, String)] = []
        if includesPath {
            rows.append(("Matched path", explanation.matchedPath))
        }
        rows.append(
            contentsOf: [
                ("Application", explanation.application ?? "Unknown"),
                ("Matched rule", explanation.matchedRuleIdentifier ?? "None"),
            ]
        )
        if let source = explanation.ruleSource, source != .builtIn {
            rows.append(("Source", source.displayName))
            if source == .rulePack, let identifier = explanation.ruleSourceIdentifier {
                rows.append(("Pack", identifier))
            }
        }
        rows.append(
            contentsOf: [
                ("Category", categoryTitle(explanation.category)),
                ("Ownership", explanation.ownership ?? "Unknown"),
                ("Deletion safety", safetyTitle(explanation.safeToDelete)),
                (
                    "Recommendation",
                    recommendationFormatter.title(for: explanation.recommendation)
                ),
                ("Risk", riskFormatter.title(for: explanation.risk)),
                ("Confidence", confidenceFormatter.title(for: explanation.confidence)),
                (
                    "Estimated recovery",
                    recoveryTitle(explanation.estimatedRecoveryBytes)
                ),
            ]
        )
        return rows
    }

    private func diagnosticsSection(
        _ explanation: RecommendationExplanation
    ) -> [String] {
        guard explanation.matchedRuleIdentifier != nil else {
            return []
        }

        return TerminalLayout.section(
            "Rule Metadata",
            rows: [
                ("Version", explanation.ruleVersion ?? "Unknown"),
                ("Author", explanation.ruleAuthor ?? "Unknown"),
                ("Purpose", explanation.purpose ?? "Unknown"),
                ("Explanation source", "Rule metadata"),
            ]
        )
    }

    private func lead(for explanation: RecommendationExplanation) -> String {
        switch explanation.recommendation {
        case .safeToClean:
            "✓ Safe to Clean"
        case .review, .requiresManualVerification:
            "⚠ Review Before Cleaning"
        case .keep, .systemManaged:
            "ℹ Keep this storage"
        case nil:
            "ℹ No matching rule found"
        }
    }

    private func recoveryTitle(_ bytes: UInt64?) -> String {
        guard let bytes else {
            return "Unknown"
        }
        return CLIValueFormatter.bytes(bytes)
    }

    private func safetyTitle(_ safeToDelete: Bool?) -> String {
        switch safeToDelete {
        case true:
            "Safe to delete"
        case false:
            "Not declared safe"
        case nil:
            "Unknown"
        }
    }

    private func categoryTitle(_ category: RuleCategory?) -> String {
        guard let category, let title = Self.categoryTitles[category] else {
            return "Unknown"
        }
        return title
    }
}
