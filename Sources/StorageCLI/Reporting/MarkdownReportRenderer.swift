import Foundation

/// Renders one report as professional GitHub-compatible Markdown.
public struct MarkdownReportRenderer: ReportRenderer, Sendable {
    /// Whether the report should include the per-node analysis table.
    public let verbose: Bool

    /// Creates a Markdown report renderer.
    public init(verbose: Bool = false) {
        self.verbose = verbose
    }

    /// Renders precomputed report sections without calculating aggregates.
    public func render(_ document: ReportDocument) throws -> String {
        var lines: [String] = []
        for section in document.sections {
            append(section, from: document, to: &lines)
        }
        return lines.joined(separator: "\n")
    }

    private func append(
        _ section: ReportSection,
        from document: ReportDocument,
        to lines: inout [String]
    ) {
        switch section {
        case .metadata:
            appendMetadata(document.metadata, to: &lines)
        case .storageSummary:
            appendStorage(document.storage, to: &lines)
        case .healthSummary:
            appendHealth(document.health, to: &lines)
        case .recommendationSummary:
            appendRecommendations(document.recommendations, to: &lines)
        case .riskSummary:
            appendRisks(document.risks, to: &lines)
        case .cleanupSummary:
            if let cleanup = document.cleanup {
                appendCleanup(cleanup, to: &lines)
            }
        case .analysisStatistics:
            appendStatistics(document.statistics, to: &lines)
        case .analyzedNodes:
            if verbose {
                appendAnalyses(document.analyses, to: &lines)
            }
        }
    }

    private func appendMetadata(
        _ metadata: ReportMetadata,
        to lines: inout [String]
    ) {
        lines.append("# \(escaped(metadata.title))")
        lines.append("")
        lines.append("| Metadata | Value |")
        lines.append("| --- | --- |")
        lines.append("| Generated | \(formattedDate(metadata.generatedAt)) |")
        lines.append("| Scanned path | \(escaped(metadata.scannedPath)) |")
    }

    private func appendStorage(
        _ storage: DoctorStorageOutput,
        to lines: inout [String]
    ) {
        appendHeading("Storage Summary", to: &lines)
        appendMetricTable(
            [
                ("Logical size", CLIValueFormatter.bytes(storage.logicalBytes)),
                ("Recoverable size", CLIValueFormatter.bytes(storage.recoverableBytes)),
                ("Recoverable", CLIValueFormatter.percent(storage.recoverablePercent)),
                ("Files", String(storage.fileCount)),
                ("Folders", String(storage.folderCount)),
                ("Analyzed nodes", String(storage.analyzedNodes)),
                ("Unknown nodes", String(storage.unknownNodes)),
            ],
            to: &lines
        )
    }

    private func appendHealth(
        _ health: ReportHealthSummary,
        to lines: inout [String]
    ) {
        appendHeading("Health Summary", to: &lines)
        appendMetricTable(
            [
                ("Overall health", health.status.title),
                ("Health score", "\(health.score.value)/100"),
                ("Total score penalty", String(health.score.penalties.total)),
            ],
            to: &lines
        )
        lines.append("")
        lines.append("Warnings:")
        if health.warnings.isEmpty {
            lines.append("- None")
        } else {
            lines.append(
                contentsOf: health.warnings.map {
                    "- \(escaped($0.message))"
                })
        }
    }

    private func appendRecommendations(
        _ summary: DoctorRecommendationSummaryOutput,
        to lines: inout [String]
    ) {
        appendHeading("Recommendation Summary", to: &lines)
        appendMetricTable(
            [
                ("Safe to clean", String(summary.safeToClean)),
                ("Requires review", String(summary.requiresReview)),
                ("Keep", String(summary.keep)),
                ("System managed", String(summary.systemManaged)),
                ("Total", String(summary.total)),
            ],
            to: &lines
        )
    }

    private func appendRisks(
        _ summary: DoctorRiskSummaryOutput,
        to lines: inout [String]
    ) {
        appendHeading("Risk Summary", to: &lines)
        appendMetricTable(
            [
                ("Critical", String(summary.critical)),
                ("Review", String(summary.review)),
                ("Safe", String(summary.safe)),
                ("Total", String(summary.total)),
            ],
            to: &lines
        )
    }

    private func appendCleanup(
        _ summary: ReportCleanupSummary,
        to lines: inout [String]
    ) {
        appendHeading("Cleanup Summary", to: &lines)
        appendMetricTable(
            [
                ("Mode", summary.isDryRun ? "Dry run" : "Apply"),
                ("Planned items", String(summary.itemCount)),
                (
                    "Estimated recovery",
                    CLIValueFormatter.bytes(summary.estimatedRecoverableBytes)
                ),
            ],
            to: &lines
        )
    }

    private func appendStatistics(
        _ statistics: ReportAnalysisStatistics,
        to lines: inout [String]
    ) {
        appendHeading("Analysis Statistics", to: &lines)
        appendMetricTable(
            [
                ("Total nodes", String(statistics.totalNodes)),
                ("Analyzed nodes", String(statistics.analyzedNodes)),
                ("Unknown nodes", String(statistics.unknownNodes)),
                ("High confidence", String(statistics.confidence.high)),
                ("Medium confidence", String(statistics.confidence.medium)),
                ("Low confidence", String(statistics.confidence.low)),
            ],
            to: &lines
        )
    }

    private func appendAnalyses(
        _ rows: [ReportAnalysisRow],
        to lines: inout [String]
    ) {
        appendHeading("Analyzed Nodes", to: &lines)
        lines.append(
            "| Path | Application | Category | Ownership | Recommendation | Risk | "
                + "Confidence | Recoverable bytes | Deletion safety |"
        )
        lines.append("| --- | --- | --- | --- | --- | --- | ---: | ---: | --- |")
        for row in rows {
            lines.append(analysisLine(row))
        }
    }

    private func analysisLine(_ row: ReportAnalysisRow) -> String {
        let recommendation = row.recommendations.map(\.rawValue).joined(separator: ", ")
        return [
            row.path,
            row.application,
            row.category.rawValue,
            row.ownership,
            recommendation,
            row.risk.rawValue,
            String(row.confidence),
            String(row.recoverableBytes),
            row.deletionSafety.rawValue,
        ].map(escaped).joined(separator: " | ").withMarkdownTableEdges
    }

    private func appendHeading(
        _ heading: String,
        to lines: inout [String]
    ) {
        lines.append("")
        lines.append("## \(heading)")
        lines.append("")
    }

    private func appendMetricTable(
        _ values: [(String, String)],
        to lines: inout [String]
    ) {
        lines.append("| Metric | Value |")
        lines.append("| --- | ---: |")
        lines.append(
            contentsOf: values.map {
                "| \(escaped($0.0)) | \(escaped($0.1)) |"
            })
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.string(from: date)
    }

    private func escaped(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "|", with: "\\|")
            .replacingOccurrences(of: "\r\n", with: "<br>")
            .replacingOccurrences(of: "\n", with: "<br>")
            .replacingOccurrences(of: "\r", with: "<br>")
    }
}

private extension String {
    var withMarkdownTableEdges: String {
        "| \(self) |"
    }
}
