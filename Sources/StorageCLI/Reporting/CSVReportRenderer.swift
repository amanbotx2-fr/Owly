/// Renders analyzed report rows as RFC 4180 CSV.
public struct CSVReportRenderer: ReportRenderer, Sendable {
    private static let columns = [
        "path",
        "application",
        "category",
        "ownership",
        "recommendation",
        "risk",
        "confidence",
        "recoverableBytes",
        "deletionSafety",
    ]

    /// Creates a stateless CSV report renderer.
    public init() {}

    /// Produces one UTF-8 row per existing analyzed node in document order.
    public func render(_ document: ReportDocument) throws -> String {
        var records = [Self.columns.map(escape).joined(separator: ",")]
        records.append(contentsOf: document.analyses.map(record))
        return records.joined(separator: "\r\n") + "\r\n"
    }

    private func record(_ row: ReportAnalysisRow) -> String {
        [
            row.path,
            row.application,
            row.category.rawValue,
            row.ownership,
            row.recommendations.map(\.rawValue).joined(separator: "|"),
            row.risk.rawValue,
            String(row.confidence),
            String(row.recoverableBytes),
            row.deletionSafety.rawValue,
        ].map(escape).joined(separator: ",")
    }

    private func escape(_ value: String) -> String {
        guard
            value.contains(",")
                || value.contains("\"")
                || value.contains("\r")
                || value.contains("\n")
        else {
            return value
        }
        return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
}
