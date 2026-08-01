import AppKit
import Foundation

/// Minimal native boundary for opening an HTML report after it is written.
protocol ReportOpener: Sendable {
    func openReport(at url: URL) async -> Bool
}

/// Opens a local report with the user's default macOS application.
struct NativeReportOpener: ReportOpener, Sendable {
    func openReport(at url: URL) async -> Bool {
        await MainActor.run {
            NSWorkspace.shared.open(url)
        }
    }
}
