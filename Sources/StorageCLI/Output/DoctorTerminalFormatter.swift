struct DoctorTerminalFormatter: Sendable {
    func render(
        _ output: DoctorCommandOutput,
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

    private func normalOutput(_ output: DoctorCommandOutput) -> String {
        TerminalLayout.document(
            title: "Doctor",
            lead: healthLead(output.overallHealth),
            sections: [
                TerminalLayout.section(
                    "Health",
                    rows: [
                        ("Path", output.path),
                        ("Overall", output.overallHealth.title),
                        ("Score", "\(output.healthScore.value)/100"),
                    ]
                ),
                storageSection(output.storage),
                nodeSection(output.storage),
                riskSection(output.risks),
                recommendationSection(output.recommendations),
                warningSection(output.warnings),
            ]
        )
    }

    private func quietOutput(_ output: DoctorCommandOutput) -> String {
        [
            "health=\(output.overallHealth.rawValue)",
            "score=\(output.healthScore.value)",
            "path=\(output.path)",
            "total=\(CLIValueFormatter.bytes(output.storage.logicalBytes))",
            "recoverable=\(CLIValueFormatter.bytes(output.storage.recoverableBytes))",
            "critical=\(output.risks.critical)",
            "review=\(output.risks.review)",
            "unknown=\(output.storage.unknownNodes)",
            "warnings=\(output.warnings.count)",
        ].joined(separator: " ")
    }

    private func verboseOutput(_ output: DoctorCommandOutput) -> String {
        [
            normalOutput(output),
            TerminalLayout.section(
                "Diagnostics",
                rows: [
                    (
                        "Analysis duration",
                        CLIValueFormatter.duration(output.durations.analysisSeconds)
                    ),
                    (
                        "Scan duration",
                        CLIValueFormatter.duration(output.durations.scanSeconds)
                    ),
                    (
                        "Confidence",
                        confidenceValues(output.confidence)
                    ),
                    (
                        "Disk fullness",
                        diskFullnessValue(output.storage.volumeUsedPercent)
                    ),
                    (
                        "Unexplained nodes",
                        CLIValueFormatter.count(output.storage.unknownNodes)
                    ),
                    (
                        "Recommendations",
                        recommendationValues(output.recommendations)
                    ),
                    ("Score calculation", healthCalculation(output.healthScore)),
                ]
            ).joined(separator: "\n"),
        ].joined(separator: "\n\n")
    }

    private func healthLead(_ health: DoctorHealthStatus) -> String {
        switch health {
        case .healthy:
            "✓ Healthy"
        case .needsAttention:
            "⚠ Needs Attention"
        case .critical:
            "✖ Critical"
        }
    }

    private func storageSection(_ storage: DoctorStorageOutput) -> [String] {
        TerminalLayout.section(
            "Storage",
            rows: [
                ("Total", CLIValueFormatter.bytes(storage.logicalBytes)),
                (
                    "Recoverable",
                    CLIValueFormatter.bytes(storage.recoverableBytes)
                ),
                (
                    "Recoverable percent",
                    CLIValueFormatter.percent(storage.recoverablePercent)
                ),
            ]
        )
    }

    private func nodeSection(_ storage: DoctorStorageOutput) -> [String] {
        TerminalLayout.section(
            "Nodes",
            rows: [
                ("Files", CLIValueFormatter.count(storage.fileCount)),
                ("Folders", CLIValueFormatter.count(storage.folderCount)),
                ("Analyzed", CLIValueFormatter.count(storage.analyzedNodes)),
                ("Unknown", CLIValueFormatter.count(storage.unknownNodes)),
            ]
        )
    }

    private func riskSection(_ risks: DoctorRiskSummaryOutput) -> [String] {
        TerminalLayout.section(
            "Risk",
            rows: [
                ("Critical", CLIValueFormatter.count(risks.critical)),
                ("Review", CLIValueFormatter.count(risks.review)),
                ("Safe", CLIValueFormatter.count(risks.safe)),
            ]
        )
    }

    private func recommendationSection(
        _ recommendations: DoctorRecommendationSummaryOutput
    ) -> [String] {
        TerminalLayout.section(
            "Recommendations",
            rows: [
                (
                    "Safe to clean",
                    CLIValueFormatter.count(recommendations.safeToClean)
                ),
                (
                    "Requires review",
                    CLIValueFormatter.count(recommendations.requiresReview)
                ),
                ("Keep", CLIValueFormatter.count(recommendations.keep)),
                (
                    "System managed",
                    CLIValueFormatter.count(recommendations.systemManaged)
                ),
            ]
        )
    }

    private func recommendationValues(
        _ recommendations: DoctorRecommendationSummaryOutput
    ) -> String {
        [
            "safe-to-clean \(recommendations.safeToClean)",
            "requires-review \(recommendations.requiresReview)",
            "keep \(recommendations.keep)",
            "system-managed \(recommendations.systemManaged)",
        ].joined(separator: " · ")
    }

    private func warningSection(_ warnings: [DoctorWarningOutput]) -> [String] {
        guard !warnings.isEmpty else {
            return TerminalLayout.section(
                "Warnings",
                lines: ["None"]
            )
        }
        return TerminalLayout.section(
            "Warnings",
            lines: warnings.map {
                "⚠ \($0.message)"
            }
        )
    }

    private func confidenceValues(_ confidence: DoctorConfidenceSummaryOutput) -> String {
        "high \(confidence.high) · medium \(confidence.medium) · low \(confidence.low)"
    }

    private func diskFullnessValue(_ volumeUsedPercent: Double?) -> String {
        guard let volumeUsedPercent else {
            return "Unavailable"
        }
        return CLIValueFormatter.percent(volumeUsedPercent)
    }

    private func healthCalculation(_ score: DoctorHealthScoreOutput) -> String {
        let penalties = score.penalties
        return
            "\(score.base)"
            + " - critical-risk \(penalties.criticalRisk)"
            + " - review-required \(penalties.reviewRequired)"
            + " - unknown-ownership \(penalties.unknownOwnership)"
            + " - low-confidence \(penalties.lowConfidence)"
            + " - recoverable-storage \(penalties.recoverableStorage)"
            + " - disk-fullness \(penalties.diskFullness)"
            + " = \(score.value)"
    }
}
