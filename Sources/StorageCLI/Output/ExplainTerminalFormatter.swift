import StorageCore

/// Renders a deterministic root-only storage explanation for terminal users.
struct ExplainTerminalFormatter: Sendable {
    func render(
        _ output: ExplainCommandOutput,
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

    private func normalOutput(_ output: ExplainCommandOutput) -> String {
        guard let classification = output.classification else {
            return [
                "Owly Explain",
                "Path: \(output.path)",
                "Classification: Unknown",
                "Deletion safety: Unknown",
                "Explanation: \(output.explanation.summary)",
                "Recommendation: Unavailable",
            ].joined(separator: "\n")
        }

        return [
            "Owly Explain",
            "Path: \(output.path)",
            "Application: \(classification.application)",
            "Category: \(title(for: classification.category))",
            "Ownership: \(classification.ownership)",
            "Deletion safety: \(title(for: classification.deletionSafety))",
            "Explanation: \(output.explanation.summary)",
            "Recommendation: \(recommendationSummary(output.recommendations))",
        ].joined(separator: "\n")
    }

    private func quietOutput(_ output: ExplainCommandOutput) -> String {
        guard let classification = output.classification else {
            return "path=\(output.path) classification=unknown"
        }

        return [
            "path=\(output.path)",
            "classification=classified",
            "application=\(classification.application)",
            "category=\(classification.category.rawValue)",
            "recommendation=\(recommendationValues(output.recommendations))",
        ].joined(separator: " ")
    }

    private func verboseOutput(_ output: ExplainCommandOutput) -> String {
        var lines = [normalOutput(output)]

        if let purpose = output.explanation.purpose {
            lines.append("Purpose: \(purpose)")
        }
        if let cleanupStrategy = output.explanation.cleanupStrategy {
            lines.append("Cleanup strategy: \(cleanupStrategy)")
        }
        if let confidence = output.confidence {
            lines.append(
                "Confidence: \(title(for: confidence.level)) "
                    + "(\(CLIValueFormatter.percent(confidence.value * 100)))"
            )
        } else {
            lines.append("Confidence: Unavailable")
        }
        if let risk = output.risk {
            lines.append("Risk: \(title(for: risk))")
        } else {
            lines.append("Risk: Unavailable")
        }
        lines.append(recoverableStorage(output.recoverableStorage))

        if let matchedRule = output.matchedRule {
            lines.append("Matched rule: \(matchedRule.identifier)")
            lines.append("Rule source: \(title(for: matchedRule.source))")
            lines.append("Match type: \(matchedRule.matchType ?? "Unavailable")")
        } else {
            lines.append("Matched rule: None")
        }

        lines.append("Explanation source: \(title(for: output.explanation.source))")
        return lines.joined(separator: "\n")
    }

    private func recommendationSummary(
        _ recommendations: [ExplainRecommendationOutput]
    ) -> String {
        guard !recommendations.isEmpty else {
            return "Unavailable"
        }
        return recommendations.map(\.title).joined(separator: " · ")
    }

    private func recommendationValues(
        _ recommendations: [ExplainRecommendationOutput]
    ) -> String {
        guard !recommendations.isEmpty else {
            return "unavailable"
        }
        return recommendations.map(\.kind.rawValue).joined(separator: ",")
    }

    private func recoverableStorage(
        _ recoverableStorage: ExplainRecoverableStorageOutput
    ) -> String {
        guard
            recoverableStorage.availability == .available,
            let bytes = recoverableStorage.bytes
        else {
            return "Recoverable storage: Unavailable"
        }
        return "Recoverable storage: \(CLIValueFormatter.bytes(bytes))"
    }

    private func title(for category: RuleCategory) -> String {
        switch category {
        case .cache:
            "Cache"
        case .buildArtifact:
            "Build Artifact"
        case .applicationData:
            "Application Data"
        case .developerTool:
            "Developer Tool"
        case .downloads:
            "Downloads"
        case .media:
            "Media"
        case .logs:
            "Logs"
        case .system:
            "System"
        case .userData:
            "User Data"
        case .other:
            "Other"
        }
    }

    private func title(for safety: ExplainDeletionSafety) -> String {
        switch safety {
        case .safeToDelete:
            "Safe to delete"
        case .notDeclaredSafe:
            "Not declared safe"
        }
    }

    private func title(for confidence: ExplainConfidenceLevel) -> String {
        switch confidence {
        case .high:
            "High"
        case .medium:
            "Medium"
        case .low:
            "Low"
        }
    }

    private func title(for risk: RiskLevel) -> String {
        switch risk {
        case .safe:
            "Safe"
        case .review:
            "Review"
        case .critical:
            "Critical"
        }
    }

    private func title(for source: ExplainRuleSource) -> String {
        switch source {
        case .declarativeRule:
            "Declarative rule"
        }
    }

    private func title(for source: ExplainExplanationSource) -> String {
        switch source {
        case .ruleMetadata:
            "Rule metadata"
        case .classificationStatus:
            "Classification status"
        }
    }
}
