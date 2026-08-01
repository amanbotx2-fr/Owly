import Foundation

// swiftlint:disable line_length

/// Renders one completed HTML projection as a standalone offline document.
struct HTMLReportRenderer: Sendable {
    let theme: HTMLTheme

    init(theme: HTMLTheme = .auto) {
        self.theme = theme
    }

    func render(_ document: HTMLReportDocument) throws -> String {
        let sections = HTMLReportSections(document: document)
        let title = HTMLEscaping.text(document.report.metadata.title)

        return [
            "<!doctype html>",
            #"<html lang="en" data-theme="\#(theme.rawValue)">"#,
            "<head>",
            #"<meta charset="utf-8">"#,
            #"<meta name="viewport" content="width=device-width, initial-scale=1">"#,
            #"<meta name="color-scheme" content="light dark">"#,
            #"<meta name="referrer" content="no-referrer">"#,
            #"<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; img-src data:; font-src 'none'; connect-src 'none'; object-src 'none'; base-uri 'none'; form-action 'none'">"#,
            "<title>\(title)</title>",
            "<style>",
            HTMLAssets.styles,
            "</style>",
            "</head>",
            "<body>",
            "<a class=\"skip-link\" href=\"#report-content\">Skip to report</a>",
            header(document),
            toolbar(),
            #"<main id="report-content">"#,
            sections.render(),
            "</main>",
            footer(document),
            "<script>",
            HTMLAssets.searchScript,
            "</script>",
            "</body>",
            "</html>",
        ].joined(separator: "\n")
    }

    private func header(_ document: HTMLReportDocument) -> String {
        let metadata = document.report.metadata
        return [
            #"<header class="report-header">"#,
            #"<div class="header-inner">"#,
            #"<p class="eyebrow">Owly storage intelligence</p>"#,
            "<h1>\(HTMLEscaping.text(metadata.title))</h1>",
            #"<p class="lede">A deterministic, read-only account of storage ownership, risk, recovery, and rule coverage.</p>"#,
            #"<dl class="header-meta">"#,
            metadataItem("Scanned", value: formattedDate(document.scanCompletedAt)),
            metadataItem("Generated", value: formattedDate(metadata.generatedAt)),
            metadataItem("Version", value: document.owlyVersion),
            metadataItem("Path", value: metadata.scannedPath),
            "</dl>",
            "</div>",
            "</header>",
        ].joined(separator: "\n")
    }

    private func toolbar() -> String {
        [
            #"<nav class="report-tools" aria-label="Report controls">"#,
            #"<div class="tools-inner">"#,
            #"<div class="search-field">"#,
            #"<label for="report-search">Search applications, rules, and recommendations</label>"#,
            #"<input id="report-search" type="search" autocomplete="off" placeholder="Filter report" aria-describedby="search-status">"#,
            "</div>",
            #"<button class="tool-button" id="expand-applications" type="button">Expand all</button>"#,
            #"<button class="tool-button" id="collapse-applications" type="button">Collapse all</button>"#,
            "</div>",
            #"<p class="search-status" id="search-status" aria-live="polite">Showing the complete report.</p>"#,
            "</nav>",
        ].joined(separator: "\n")
    }

    private func footer(_ document: HTMLReportDocument) -> String {
        [
            #"<footer class="report-footer">"#,
            "Generated locally by Owly \(HTMLEscaping.text(document.owlyVersion)). ",
            "This standalone report contains no remote assets, analytics, or telemetry.",
            "</footer>",
        ].joined()
    }

    private func metadataItem(_ label: String, value: String) -> String {
        "<div><dt>\(HTMLEscaping.text(label))</dt><dd>\(HTMLEscaping.text(value))</dd></div>"
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.string(from: date)
    }
}
// swiftlint:enable line_length
