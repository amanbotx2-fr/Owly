import Foundation

/// The minimal output-file boundary used by `owly report`.
protocol ReportFileWriter: Sendable {
    /// Writes one complete UTF-8 report to the supplied file URL.
    func write(_ report: String, to url: URL) async throws
}

/// The production report-file adapter backed by an atomic Foundation write.
struct NativeReportFileWriter: ReportFileWriter, Sendable {
    func write(_ report: String, to url: URL) async throws {
        do {
            try Data(report.utf8).write(to: url, options: .atomic)
        } catch {
            throw ReportError.outputWriteFailed(path: url.path)
        }
    }
}
