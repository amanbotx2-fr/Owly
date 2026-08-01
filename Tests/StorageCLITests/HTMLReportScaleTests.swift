import XCTest

@testable import StorageCLI

final class HTMLReportScaleTests: XCTestCase {
    func testZeroApplicationsProducesCompleteEmptyState() throws {
        let output = try HTMLReportRenderer().render(
            ReportTestFixtures.largeHTMLDocument(applicationCount: 0)
        )

        XCTAssertTrue(output.contains("No applications were recognized"))
        XCTAssertTrue(output.contains("No recoverable items were identified"))
        XCTAssertTrue(output.contains("No application attribution is available"))
        XCTAssertTrue(output.contains("No protected descendants were skipped"))
    }

    func testOneHundredApplicationsRemainOrderedAndSearchable() throws {
        let output = try HTMLReportRenderer().render(
            ReportTestFixtures.largeHTMLDocument(applicationCount: 100)
        )

        XCTAssertEqual(
            output.components(separatedBy: #"<details class="application""#).count - 1, 100)
        XCTAssertLessThan(
            try XCTUnwrap(
                output.range(of: "Application 000").map {
                    output.distance(from: output.startIndex, to: $0.lowerBound)
                }),
            try XCTUnwrap(
                output.range(of: "Application 099").map {
                    output.distance(from: output.startIndex, to: $0.lowerBound)
                })
        )
        XCTAssertTrue(output.contains(#"data-searchable="application 099 rule-99""#))
    }

    func testHugeReportRenderingIsCompleteAndRepeatable() throws {
        let document = ReportTestFixtures.largeHTMLDocument(applicationCount: 1_000)
        let renderer = HTMLReportRenderer(theme: .dark)

        let first = try renderer.render(document)
        let second = try renderer.render(document)

        XCTAssertEqual(first, second)
        XCTAssertGreaterThan(first.utf8.count, 900_000)
        XCTAssertTrue(first.contains("Application 999"))
        XCTAssertTrue(first.hasSuffix("</html>"))
    }
}
