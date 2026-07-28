struct ScanTerminalFormatter: Sendable {
    func render(
        _ output: ScanCommandOutput,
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

    private func normalOutput(_ output: ScanCommandOutput) -> String {
        [
            "Owly Scan",
            "Path: \(output.path)",
            "Analysis duration: \(CLIValueFormatter.duration(output.durations.analysisSeconds))",
            "Logical size: \(CLIValueFormatter.bytes(output.storage.logicalBytes))",
            "Total nodes: \(output.nodes.total)",
            "Analyzed nodes: \(output.nodes.analyzed)",
            "Recoverable: \(CLIValueFormatter.bytes(output.storage.recoverableBytes))",
            "Recommendations: \(recommendationSummary(output.recommendations))",
            "Highest risk: \(output.highestRisk.title)",
        ].joined(separator: "\n")
    }

    private func verboseOutput(_ output: ScanCommandOutput) -> String {
        [
            normalOutput(output),
            "Scan duration: \(CLIValueFormatter.duration(output.durations.scanSeconds))",
            "Files: \(output.nodes.files)",
            "Folders: \(output.nodes.folders)",
            "Unexplained nodes: \(output.nodes.unexplained)",
            "Volume capacity: \(CLIValueFormatter.bytes(output.storage.volumeCapacityBytes))",
            "Volume used: \(CLIValueFormatter.bytes(output.storage.volumeUsedBytes))",
            "Volume free: \(CLIValueFormatter.bytes(output.storage.volumeFreeBytes))",
        ].joined(separator: "\n")
    }

    private func quietOutput(_ output: ScanCommandOutput) -> String {
        [
            "path=\(output.path)",
            "duration=\(CLIValueFormatter.duration(output.durations.analysisSeconds))",
            "logical=\(CLIValueFormatter.bytes(output.storage.logicalBytes))",
            "nodes=\(output.nodes.total)",
            "analyzed=\(output.nodes.analyzed)",
            "recoverable=\(CLIValueFormatter.bytes(output.storage.recoverableBytes))",
            "recommendations=\(recommendationSummary(output.recommendations))",
            "highest-risk=\(output.highestRisk.rawValue)",
        ].joined(separator: " ")
    }

    private func recommendationSummary(_ summary: ScanRecommendationOutput) -> String {
        [
            "keep \(summary.keep)",
            "review \(summary.review)",
            "safe-to-clean \(summary.safeToClean)",
            "manual-verification \(summary.requiresManualVerification)",
            "system-managed \(summary.systemManaged)",
        ].joined(separator: ", ")
    }
}
