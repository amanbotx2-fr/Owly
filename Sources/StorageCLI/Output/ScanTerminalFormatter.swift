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
        TerminalLayout.document(
            title: "Scan",
            lead: "✓ Analysis complete",
            sections: [
                TerminalLayout.section(
                    "Overview",
                    rows: [
                        ("Path", output.path),
                        (
                            "Duration",
                            CLIValueFormatter.duration(output.durations.analysisSeconds)
                        ),
                    ]
                ),
                TerminalLayout.section(
                    "Storage",
                    rows: [
                        (
                            "Logical size",
                            CLIValueFormatter.bytes(output.storage.logicalBytes)
                        ),
                        (
                            "Recoverable",
                            CLIValueFormatter.bytes(output.storage.recoverableBytes)
                        ),
                    ]
                ),
                TerminalLayout.section(
                    "Nodes",
                    rows: [
                        ("Total", CLIValueFormatter.count(output.nodes.total)),
                        ("Analyzed", CLIValueFormatter.count(output.nodes.analyzed)),
                    ]
                ),
                recommendationSection(output.recommendations),
                TerminalLayout.section(
                    "Risk",
                    rows: [
                        ("Highest risk", output.highestRisk.title)
                    ]
                ),
            ]
        )
    }

    private func verboseOutput(_ output: ScanCommandOutput) -> String {
        [
            normalOutput(output),
            TerminalLayout.section(
                "Details",
                rows: [
                    (
                        "Scan duration",
                        CLIValueFormatter.duration(output.durations.scanSeconds)
                    ),
                    ("Files", CLIValueFormatter.count(output.nodes.files)),
                    ("Folders", CLIValueFormatter.count(output.nodes.folders)),
                    ("Unexplained", CLIValueFormatter.count(output.nodes.unexplained)),
                    (
                        "Volume capacity",
                        CLIValueFormatter.bytes(output.storage.volumeCapacityBytes)
                    ),
                    (
                        "Volume used",
                        CLIValueFormatter.bytes(output.storage.volumeUsedBytes)
                    ),
                    (
                        "Volume free",
                        CLIValueFormatter.bytes(output.storage.volumeFreeBytes)
                    ),
                ]
            ).joined(separator: "\n"),
        ].joined(separator: "\n\n")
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

    private func recommendationSection(
        _ summary: ScanRecommendationOutput
    ) -> [String] {
        TerminalLayout.section(
            "Recommendations",
            rows: [
                ("Keep", CLIValueFormatter.count(summary.keep)),
                ("Review", CLIValueFormatter.count(summary.review)),
                ("Safe to clean", CLIValueFormatter.count(summary.safeToClean)),
                (
                    "Manual verification",
                    CLIValueFormatter.count(summary.requiresManualVerification)
                ),
                ("System managed", CLIValueFormatter.count(summary.systemManaged)),
            ]
        )
    }
}
