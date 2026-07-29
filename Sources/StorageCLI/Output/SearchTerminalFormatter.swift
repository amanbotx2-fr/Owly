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
        var lines = [
            "Owly Search",
            "Root: \(output.rootPath)",
            "Query: \(output.query)",
            "Results: \(output.totalResults)",
        ]
        if let filters = filterSummary(output.filters) {
            lines.append("Filters: \(filters)")
        }
        guard !output.results.isEmpty else {
            lines.append("No matching storage entries found.")
            return lines.joined(separator: "\n")
        }

        for (index, result) in output.results.enumerated() {
            lines.append("\(index + 1). \(result.name) — \(result.path)")
            lines.append("   \(metadataSummary(result))")
        }
        return lines.joined(separator: "\n")
    }

    private func quietOutput(_ output: SearchCommandOutput) -> String {
        "query=\(output.query) root=\(output.rootPath) results=\(output.totalResults)"
    }

    private func verboseOutput(_ output: SearchCommandOutput) -> String {
        var lines = [normalOutput(output)]
        for (index, result) in output.results.enumerated() {
            lines.append("Result \(index + 1) details:")
            lines.append("   Explanation: \(result.explanation ?? "Unavailable")")
            lines.append("   Confidence: \(confidenceSummary(result.confidence))")
            lines.append("   Deletion safety: \(deletionSafetySummary(result.deletionSafety))")
            lines.append(
                "   Recoverable bytes: \(recoverableBytesSummary(result.recoverableBytes))")
        }
        return lines.joined(separator: "\n")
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
