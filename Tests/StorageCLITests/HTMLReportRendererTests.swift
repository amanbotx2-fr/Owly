import XCTest

@testable import StorageCLI

final class HTMLReportRendererTests: XCTestCase {
    func testStandaloneDocumentContainsEveryRequiredSection() throws {
        let output = try render()

        XCTAssertTrue(output.hasPrefix("<!doctype html>\n<html lang=\"en\""))
        for section in [
            "Overview",
            "Storage Summary",
            "Application Breakdown",
            "Largest Recoverable Items",
            "Rule Analytics",
            "Storage Attribution",
            "Warnings",
        ] {
            XCTAssertTrue(output.contains(">\(section)</h2>"), "Missing \(section)")
        }
        XCTAssertTrue(output.contains("Owly version"))
        XCTAssertTrue(output.contains("Rules matched"))
        XCTAssertTrue(output.contains("Unknown storage"))
        XCTAssertTrue(output.contains("Matched rules"))
        XCTAssertTrue(output.contains("Application</span><strong>"))
    }

    func testDarkLightAndAutomaticThemesAreEmbeddedDeterministically() throws {
        let document = try ReportTestFixtures.htmlDocument()
        let dark = try HTMLReportRenderer(theme: .dark).render(document)
        let light = try HTMLReportRenderer(theme: .light).render(document)
        let automatic = try HTMLReportRenderer(theme: .auto).render(document)

        XCTAssertTrue(dark.contains(#"<html lang="en" data-theme="dark">"#))
        XCTAssertTrue(light.contains(#"<html lang="en" data-theme="light">"#))
        XCTAssertTrue(automatic.contains(#"<html lang="en" data-theme="auto">"#))
        XCTAssertTrue(automatic.contains("@media (prefers-color-scheme: dark)"))
        XCTAssertEqual(dark, try HTMLReportRenderer(theme: .dark).render(document))
    }

    func testAssetsAreOfflineEmbeddedSearchableAndPrintable() throws {
        let output = try render()

        XCTAssertTrue(output.contains("<style>"))
        XCTAssertTrue(output.contains("<script>"))
        XCTAssertTrue(output.contains("search.addEventListener('input'"))
        XCTAssertTrue(output.contains("@media print"))
        XCTAssertTrue(output.contains("@media (max-width: 560px)"))
        XCTAssertFalse(output.contains("<link"))
        XCTAssertFalse(output.contains("<script src="))
        XCTAssertFalse(output.contains("https://"))
        XCTAssertFalse(output.contains("http://"))
    }

    func testSemanticAccessibilityAndCollapsedApplications() throws {
        let output = try render()

        XCTAssertTrue(output.contains("<a class=\"skip-link\" href=\"#report-content\">"))
        XCTAssertTrue(output.contains(#"<main id="report-content">"#))
        XCTAssertTrue(output.contains(#"<nav class="report-tools" aria-label="Report controls">"#))
        XCTAssertTrue(output.contains(#"<label for="report-search">"#))
        XCTAssertTrue(output.contains(#"aria-live="polite""#))
        XCTAssertTrue(output.contains(#"role="img""#))
        XCTAssertTrue(output.contains("<title>Storage recommendation distribution</title>"))
        XCTAssertTrue(output.contains("<desc>"))
        XCTAssertTrue(output.contains(#"<details class="application" data-searchable="#))
        XCTAssertFalse(output.contains(#"<details class="application" open"#))
    }

    func testAnalysisValuesAreEscapedBeforeEnteringMarkup() throws {
        let source = try ReportTestFixtures.htmlDocument()
        let report = report(
            source.report,
            title: #"Owly <script>alert("title")</script>"#,
            path: #"/tmp/<img src=x onerror="alert(1)">"#
        )
        let document = HTMLReportDocument(
            report: report,
            scanCompletedAt: source.scanCompletedAt,
            owlyVersion: source.owlyVersion,
            analytics: source.analytics,
            attribution: source.attribution,
            applications: source.applications,
            largestRecoverableItems: source.largestRecoverableItems,
            warnings: source.warnings,
            ruleSources: source.ruleSources
        )
        let output = try HTMLReportRenderer().render(document)

        XCTAssertFalse(output.contains("<script>alert"))
        XCTAssertFalse(output.contains("<img src=x"))
        XCTAssertTrue(output.contains("&lt;script&gt;alert(&quot;title&quot;)&lt;/script&gt;"))
        XCTAssertTrue(output.contains("&lt;img src=x onerror=&quot;alert(1)&quot;&gt;"))
    }

    func testHTMLMatchesDeterministicSnapshot() throws {
        let output = try render()

        XCTAssertEqual(stableChecksum(output), 9_335_714_723_329_117_480)
    }

    private func render() throws -> String {
        try HTMLReportRenderer().render(
            ReportTestFixtures.htmlDocument()
        )
    }

    private func report(
        _ source: ReportDocument,
        title: String,
        path: String
    ) -> ReportDocument {
        ReportDocument(
            metadata: ReportMetadata(
                title: title,
                generatedAt: source.metadata.generatedAt,
                scannedPath: path
            ),
            sections: source.sections,
            storage: source.storage,
            health: source.health,
            recommendations: source.recommendations,
            risks: source.risks,
            cleanup: source.cleanup,
            statistics: source.statistics,
            analyses: source.analyses
        )
    }

    private func stableChecksum(_ value: String) -> UInt64 {
        value.utf8.reduce(UInt64(14_695_981_039_346_656_037)) {
            ($0 ^ UInt64($1)) &* 1_099_511_628_211
        }
    }
}
