import StorageCore

/// Renders deterministic terminal warnings for descendants omitted by the scanner.
struct ScanWarningFormatter: Sendable {
    func render(
        _ diagnostics: [ScannerDiagnostic],
        verbosity: Verbosity
    ) -> String {
        let orderedDiagnostics = diagnostics.sorted(by: isOrderedBefore)
        let paths = orderedUniqueValues(orderedDiagnostics.map(\.path))
        let reasons = orderedUniqueValues(orderedDiagnostics.map(\.reason))

        var sections = [
            TerminalLayout.section(
                "Skipped Directories",
                lines: paths.map(TerminalLayout.bullet)
            ),
            TerminalLayout.section(
                "Reason",
                lines: [reasons.joined(separator: " · ")]
            ),
            TerminalLayout.section(
                "Guidance",
                lines: ["Grant Full Disk Access for complete coverage."]
            ),
        ]

        if verbosity == .verbose {
            sections.append(diagnosticsSection(orderedDiagnostics))
        }

        return TerminalLayout.document(
            title: "Scan Warnings",
            lead: "⚠ Scan completed with warnings.",
            sections: sections
        )
    }

    private func diagnosticsSection(
        _ diagnostics: [ScannerDiagnostic]
    ) -> [String] {
        var lines = ["Permission Diagnostics"]

        for (index, diagnostic) in diagnostics.enumerated() {
            if index > 0 {
                lines.append("")
            }
            lines.append(
                contentsOf: TerminalLayout.alignedRows([
                    ("Path", diagnostic.path),
                    ("API", diagnostic.api.rawValue),
                    ("Cocoa error code", errorCode(diagnostic.cocoaErrorCode)),
                    ("POSIX error code", errorCode(diagnostic.posixErrorCode)),
                    ("Reason", diagnostic.reason),
                ]))
        }
        return lines
    }

    private func orderedUniqueValues(_ values: [String]) -> [String] {
        var seen: Set<String> = []
        return values.sorted().filter { seen.insert($0).inserted }
    }

    private func errorCode(_ code: Int?) -> String {
        code.map(String.init) ?? "Unavailable"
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
