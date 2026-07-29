import StorageCore

/// Renders deterministic Search results for terminal users.
struct SearchTerminalFormatter: Sendable {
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

    func render(
        _ output: SearchCommandOutput,
        verbosity: Verbosity
    ) -> String {
        switch verbosity {
        case .quiet:
            quietOutput(output)
        case .normal:
            normalOutput(output)
        case .verbose:
            verboseOutput(output)
        }
    }

    private func normalOutput(_ output: SearchCommandOutput) -> String {
        var contextRows = [
            ("Root", output.rootPath),
            ("Query", output.query),
            ("Results", CLIValueFormatter.count(output.totalResults)),
        ]
        if let filters = filterSummary(output.filters) {
            contextRows.append(("Filters", filters))
        }

        var sections = [
            TerminalLayout.section(
                "Overview",
                rows: contextRows
            )
        ]
        guard !output.results.isEmpty else {
            sections.append(
                TerminalLayout.section(
                    "Results",
                    lines: ["No matching storage entries found."]
                )
            )
            return TerminalLayout.document(
                title: "Search",
                lead: "ℹ No matches",
                sections: sections
            )
        }

        var resultLines: [String] = []
        for (index, result) in output.results.enumerated() {
            resultLines.append("\(index + 1). \(result.name)")
            resultLines.append("   Path: \(result.path)")
            resultLines.append("   \(metadataSummary(result))")
        }
        sections.append(["Results"] + resultLines.map { "  \($0)" })

        return TerminalLayout.document(
            title: "Search",
            lead:
                "✓ \(CLIValueFormatter.count(output.totalResults)) "
                + "result\(output.totalResults == 1 ? "" : "s")",
            sections: sections
        )
    }

    private func quietOutput(_ output: SearchCommandOutput) -> String {
        "query=\(output.query) root=\(output.rootPath) results=\(output.totalResults)"
    }

    private func verboseOutput(_ output: SearchCommandOutput) -> String {
        guard !output.results.isEmpty else {
            return normalOutput(output)
        }

        var lines: [String] = []
        for (index, result) in output.results.enumerated() {
            lines.append("Result \(index + 1)")
            lines.append("  Explanation      \(result.explanation ?? "Unavailable")")
            lines.append("  Confidence       \(confidenceSummary(result.confidence))")
            lines.append(
                "  Deletion safety  \(deletionSafetySummary(result.deletionSafety))"
            )
            lines.append(
                "  Recoverable bytes \(recoverableBytesSummary(result.recoverableBytes))"
            )
        }
        return [
            normalOutput(output),
            TerminalLayout.section(
                "Details",
                lines: lines
            ).joined(separator: "\n"),
        ].joined(separator: "\n\n")
    }

    private func metadataSummary(_ result: SearchResultOutput) -> String {
        [
            result.application ?? "Unknown application",
            categoryTitle(result.category),
            result.ownership ?? "Unknown owner",
            recommendationSummary(result.recommendations),
            riskSummary(result.risk),
            recoverableSummary(result.recoverableBytes),
        ].joined(separator: " · ")
    }

    private func filterSummary(_ filters: SearchFiltersOutput) -> String? {
        var values: [String] = []
        if let risk = filters.risk {
            values.append("risk=\(risk.rawValue)")
        }
        if let recommendation = filters.recommendation {
            values.append("recommendation=\(recommendation.rawValue)")
        }
        if let owner = filters.owner {
            values.append("owner=\(owner)")
        }
        if let category = filters.category {
            values.append("category=\(category.rawValue)")
        }
        return values.isEmpty ? nil : values.joined(separator: ", ")
    }

    private func categoryTitle(_ category: RuleCategory?) -> String {
        category.flatMap { Self.categoryTitles[$0] } ?? "Unknown category"
    }

    private func recommendationSummary(
        _ recommendations: [SearchRecommendationKind]
    ) -> String {
        guard !recommendations.isEmpty else {
            return "No recommendation"
        }
        return recommendations.map(\.title).joined(separator: ", ")
    }

    private func riskSummary(_ risk: RiskLevel?) -> String {
        guard let risk else {
            return "Unknown risk"
        }
        return "Risk \(risk.rawValue.capitalized)"
    }

    private func recoverableSummary(_ bytes: UInt64?) -> String {
        guard let bytes else {
            return "Recovery unavailable"
        }
        return "\(CLIValueFormatter.bytes(bytes)) recoverable"
    }

    private func confidenceSummary(_ confidence: Double?) -> String {
        guard let confidence else {
            return "Unavailable"
        }
        return "\(confidenceLevel(confidence)) (\(CLIValueFormatter.percent(confidence * 100)))"
    }

    private func confidenceLevel(_ confidence: Double) -> String {
        if confidence < 0.75 {
            return "Low"
        }
        if confidence < 0.9 {
            return "Medium"
        }
        return "High"
    }

    private func deletionSafetySummary(_ safety: SearchDeletionSafety?) -> String {
        switch safety {
        case .safeToDelete:
            "Safe to delete"
        case .notDeclaredSafe:
            "Not declared safe"
        case nil:
            "Unavailable"
        }
    }

    private func recoverableBytesSummary(_ bytes: UInt64?) -> String {
        guard let bytes else {
            return "Unavailable"
        }
        return String(bytes)
    }
}
