import StorageCore

/// Renders compact attribution highlights after the existing scan analytics.
struct AttributionSummaryFormatter: Sendable {
    private let limit: Int

    init(limit: Int = 5) {
        self.limit = max(0, limit)
    }

    func render(_ report: ApplicationAttributionReport) -> String {
        TerminalLayout.document(
            title: "Application Attribution",
            sections: [
                applicationSection(
                    "Top Applications",
                    applications: Array(report.applications.prefix(limit)),
                    value: \.totalBytes
                ),
                applicationSection(
                    "Largest Recoverable Applications",
                    applications: Array(
                        report.applications
                            .filter { $0.recoverableBytes > 0 }
                            .sorted(by: recoverableOrder)
                            .prefix(limit)
                    ),
                    value: \.recoverableBytes
                ),
            ]
        )
    }

    private func applicationSection(
        _ title: String,
        applications: [ApplicationAttribution],
        value: KeyPath<ApplicationAttribution, UInt64>
    ) -> [String] {
        guard !applications.isEmpty else {
            return TerminalLayout.section(title, lines: ["None"])
        }
        return TerminalLayout.section(
            title,
            rows: applications.map {
                ($0.name, CLIValueFormatter.bytes($0[keyPath: value]))
            }
        )
    }

    private func recoverableOrder(
        _ first: ApplicationAttribution,
        _ second: ApplicationAttribution
    ) -> Bool {
        if first.recoverableBytes != second.recoverableBytes {
            return first.recoverableBytes > second.recoverableBytes
        }
        return first.name < second.name
    }
}
