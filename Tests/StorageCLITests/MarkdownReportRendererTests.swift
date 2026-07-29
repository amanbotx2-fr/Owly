import XCTest

@testable import StorageCLI

final class MarkdownReportRendererTests: XCTestCase {
    func testMarkdownContainsEveryRequiredSummary() throws {
        let output = try MarkdownReportRenderer().render(
            ReportTestFixtures.document()
        )

        XCTAssertTrue(output.hasPrefix("# Owly Storage Report\n"))
        XCTAssertTrue(output.contains("| Generated | 2031-06-23T16:53:20Z |"))
        XCTAssertTrue(output.contains("| Scanned path | /workspace |"))
        XCTAssertTrue(output.contains("## Storage Summary"))
        XCTAssertTrue(output.contains("## Health Summary"))
        XCTAssertTrue(output.contains("## Recommendation Summary"))
        XCTAssertTrue(output.contains("## Risk Summary"))
        XCTAssertTrue(output.contains("## Cleanup Summary"))
        XCTAssertTrue(output.contains("## Analysis Statistics"))
        XCTAssertFalse(output.contains("## Analyzed Nodes"))
    }

    func testVerboseMarkdownIncludesPrebuiltAnalysisRows() throws {
        let output = try MarkdownReportRenderer(
            verbose: true
        ).render(
            ReportTestFixtures.document()
        )

        XCTAssertTrue(output.contains("## Analyzed Nodes"))
        XCTAssertTrue(output.contains("| /workspace/alpha-cache | Alpha |"))
        XCTAssertTrue(output.contains("safe-to-clean"))
        XCTAssertTrue(output.contains("safe-to-delete"))
    }

    func testMarkdownOmitsUnavailableCleanupSection() throws {
        let output = try MarkdownReportRenderer().render(
            ReportTestFixtures.document(includesCleanup: false)
        )

        XCTAssertFalse(output.contains("## Cleanup Summary"))
    }

    func testMarkdownEscapesTableBreakingContentDeterministically() throws {
        let document = ReportTestFixtures.minimalDocument(
            analyses: [ReportTestFixtures.escapedRow()]
        )
        let renderer = MarkdownReportRenderer(verbose: true)

        let first = try renderer.render(document)
        let second = try renderer.render(document)

        XCTAssertEqual(first, second)
        XCTAssertTrue(first.contains("Owner<br>Team"))
        XCTAssertTrue(first.contains(#"App, "Suite""#))
    }
}
