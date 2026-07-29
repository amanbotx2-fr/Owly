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
            return TerminalLayout.document(
                title: "Explain",
                lead: "ℹ No matching classification",
                sections: [
                    TerminalLayout.section(
                        "Classification",
                        rows: [
                            ("Path", output.path),
                            ("Classification", "Unknown"),
                            ("Deletion safety", "Unknown"),
                            ("Recommendation", "Unavailable"),
                        ]
                    ),
                    TerminalLayout.section(
                        "Details",
                        lines: [output.explanation.summary]
                    ),
                ]
            )
        }

        return TerminalLayout.document(
            title: "Explain",
            lead: classificationLead(output),
            sections: [
                TerminalLayout.section(
                    "Classification",
                    rows: [
                        ("Path", output.path),
                        ("Application", classification.application),
                        ("Category", title(for: classification.category)),
                        ("Ownership", classification.ownership),
                        (
                            "Deletion safety",
                            title(for: classification.deletionSafety)
                        ),
                        (
                            "Recommendation",
                            recommendationSummary(output.recommendations)
                        ),
                    ]
                ),
                TerminalLayout.section(
                    "Details",
                    lines: [output.explanation.summary]
                ),
            ]
        )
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
        var rows: [(String, String)] = []

        if let purpose = output.explanation.purpose {
            rows.append(("Purpose", purpose))
        }
        if let cleanupStrategy = output.explanation.cleanupStrategy {
            rows.append(("Cleanup strategy", cleanupStrategy))
        }
        if let confidence = output.confidence {
            rows.append(
                (
                    "Confidence",
                    "\(title(for: confidence.level)) "
                        + "(\(CLIValueFormatter.percent(confidence.value * 100)))"
                )
            )
        } else {
            rows.append(("Confidence", "Unavailable"))
        }
        if let risk = output.risk {
            rows.append(("Risk", title(for: risk)))
        } else {
            rows.append(("Risk", "Unavailable"))
        }
        rows.append(
            ("Recoverable storage", recoverableStorageValue(output.recoverableStorage))
        )

        if let matchedRule = output.matchedRule {
            rows.append(("Matched rule", matchedRule.identifier))
            rows.append(("Rule source", title(for: matchedRule.source)))
            rows.append(("Match type", matchedRule.matchType ?? "Unavailable"))
        } else {
            rows.append(("Matched rule", "None"))
        }

        rows.append(
            ("Explanation source", title(for: output.explanation.source))
        )
        return [
            normalOutput(output),
            TerminalLayout.section(
                "Diagnostics",
                rows: rows
            ).joined(separator: "\n"),
        ].joined(separator: "\n\n")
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

    private func recoverableStorageValue(
        _ recoverableStorage: ExplainRecoverableStorageOutput
    ) -> String {
        guard
            recoverableStorage.availability == .available,
            let bytes = recoverableStorage.bytes
        else {
            return "Unavailable"
        }
        return CLIValueFormatter.bytes(bytes)
    }

    private func classificationLead(_ output: ExplainCommandOutput) -> String {
        switch output.risk {
        case .safe:
            "✓ Classified as safe"
        case .review:
            "⚠ Review recommended"
        case .critical:
            "✖ Critical classification"
        case nil:
            "ℹ Classification available"
        }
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
