struct ScanContext: Sendable {
    let configuration: ScannerConfiguration
    let excludedPaths: Set<String>
    let cancellation: ScannerCancellation
    let progressReporter: ScannerProgressReporter
    let diagnosticRecorder: ScannerDiagnosticRecorder
}

struct IndexedScanOutcome: Sendable {
    let index: Int
    let node: ScanNode?
    let diagnostic: ScannerDiagnostic?
}

actor ScannerDiagnosticRecorder {
    private var diagnostics: Set<ScannerDiagnostic> = []

    func record(_ diagnostic: ScannerDiagnostic) {
        diagnostics.insert(diagnostic)
    }

    func snapshot() -> [ScannerDiagnostic] {
        diagnostics.sorted(by: isOrderedBefore)
    }

    private func isOrderedBefore(
        _ first: ScannerDiagnostic,
        _ second: ScannerDiagnostic
    ) -> Bool {
        if first.path != second.path {
            return first.path < second.path
        }
        if first.api.rawValue != second.api.rawValue {
            return first.api.rawValue < second.api.rawValue
        }
        if first.cocoaErrorCode != second.cocoaErrorCode {
            return (first.cocoaErrorCode ?? Int.min)
                < (second.cocoaErrorCode ?? Int.min)
        }
        if first.posixErrorCode != second.posixErrorCode {
            return (first.posixErrorCode ?? Int.min)
                < (second.posixErrorCode ?? Int.min)
        }
        return first.reason < second.reason
    }
}
