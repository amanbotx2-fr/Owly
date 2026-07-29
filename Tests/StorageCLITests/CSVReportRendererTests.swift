import XCTest

@testable import StorageCLI

final class CSVReportRendererTests: XCTestCase {
    func testCSVUsesStableSpreadsheetSchemaAndDocumentOrder() throws {
        let document = try ReportTestFixtures.document()
        let output = try CSVReportRenderer().render(document)
        let records = output.components(separatedBy: "\r\n")

        XCTAssertEqual(
            records[0],
            "path,application,category,ownership,recommendation,risk,confidence,"
                + "recoverableBytes,deletionSafety"
        )
        XCTAssertEqual(records.count, document.analyses.count + 2)
        XCTAssertTrue(records[1].hasPrefix("/workspace/alpha-cache,Alpha,"))
        XCTAssertTrue(output.hasSuffix("\r\n"))
    }

    func testCSVEscapesCommasQuotesAndNewlinesPerRFC4180() throws {
        let document = ReportTestFixtures.minimalDocument(
            analyses: [ReportTestFixtures.escapedRow()]
        )
        let output = try CSVReportRenderer().render(document)
        let expectedRow =
            #""/tmp/a,b","App, ""Suite""",cache,"Owner"# + "\n"
            + #"Team",safe-to-clean,safe,0.95,42,safe-to-delete"#

        XCTAssertTrue(output.contains(expectedRow))
    }

    func testEmptyAnalysisProducesHeaderOnlyCSV() throws {
        let output = try CSVReportRenderer().render(
            ReportTestFixtures.minimalDocument()
        )

        XCTAssertEqual(
            output,
            "path,application,category,ownership,recommendation,risk,confidence,"
                + "recoverableBytes,deletionSafety\r\n"
        )
    }

    func testRepeatedCSVRenderingIsDeterministic() throws {
        let document = try ReportTestFixtures.document()
        let renderer = CSVReportRenderer()

        XCTAssertEqual(
            try renderer.render(document),
            try renderer.render(document)
        )
    }
}
