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
        [
            "Owly Doctor",
            "Path: \(output.path)",
            "Overall health: \(output.overallHealth.title)",
            "Health score: \(output.healthScore.value)/100",
            storageSummary(output.storage),
            nodeSummary(output.storage),
            riskSummary(output.risks),
            recommendationSummary(output.recommendations),
            warningSummary(output.warnings),
        ].joined(separator: "\n")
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
            "Analysis duration: \(CLIValueFormatter.duration(output.durations.analysisSeconds))",
            "Scan duration: \(CLIValueFormatter.duration(output.durations.scanSeconds))",
            confidenceSummary(output.confidence),
            diskFullnessSummary(output.storage.volumeUsedPercent),
            "Unexplained nodes: \(output.storage.unknownNodes)",
            "Recommendation breakdown: \(recommendationValues(output.recommendations))",
            healthCalculation(output.healthScore),
        ].joined(separator: "\n")
    }

    private func storageSummary(_ storage: DoctorStorageOutput) -> String {
        "Storage: total \(CLIValueFormatter.bytes(storage.logicalBytes)) · "
            + "recoverable \(CLIValueFormatter.bytes(storage.recoverableBytes)) "
            + "(\(CLIValueFormatter.percent(storage.recoverablePercent)))"
    }

    private func nodeSummary(_ storage: DoctorStorageOutput) -> String {
        "Nodes: files \(storage.fileCount) · folders \(storage.folderCount) · "
            + "analyzed \(storage.analyzedNodes) · unknown \(storage.unknownNodes)"
    }

    private func riskSummary(_ risks: DoctorRiskSummaryOutput) -> String {
        "Risks: critical \(risks.critical) · review \(risks.review) · safe \(risks.safe)"
    }

    private func recommendationSummary(
        _ recommendations: DoctorRecommendationSummaryOutput
    ) -> String {
        "Recommendations: \(recommendationValues(recommendations))"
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

    private func warningSummary(_ warnings: [DoctorWarningOutput]) -> String {
        guard !warnings.isEmpty else {
            return "Warnings: None"
        }
        let messages = warnings.map(\.message).joined(separator: " | ")
        return "Warnings: \(messages)"
    }

    private func confidenceSummary(_ confidence: DoctorConfidenceSummaryOutput) -> String {
        "Confidence distribution: high \(confidence.high) · medium \(confidence.medium) · "
            + "low \(confidence.low)"
    }

    private func diskFullnessSummary(_ volumeUsedPercent: Double?) -> String {
        guard let volumeUsedPercent else {
            return "Disk fullness: unavailable"
        }
        return "Disk fullness: \(CLIValueFormatter.percent(volumeUsedPercent))"
    }

    private func healthCalculation(_ score: DoctorHealthScoreOutput) -> String {
        let penalties = score.penalties
        return
            "Health score calculation: \(score.base)"
            + " - critical-risk \(penalties.criticalRisk)"
            + " - review-required \(penalties.reviewRequired)"
            + " - unknown-ownership \(penalties.unknownOwnership)"
            + " - low-confidence \(penalties.lowConfidence)"
            + " - recoverable-storage \(penalties.recoverableStorage)"
            + " - disk-fullness \(penalties.diskFullness)"
            + " = \(score.value)"
    }
}
