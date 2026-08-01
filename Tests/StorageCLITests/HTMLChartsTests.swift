import XCTest

@testable import StorageCLI

final class HTMLChartsTests: XCTestCase {
    func testChartsUseAccessibleInlineSVGWithoutScripts() {
        let recommendations = RecommendationStatistics(
            safeBytes: 40,
            reviewBytes: 30,
            keepBytes: 20,
            unknownBytes: 10
        )
        let charts = HTMLCharts()
        let donut = charts.recommendationDonut(recommendations)
        let stack = charts.storageStack(recommendations)
        let bars = charts.applicationBars(
            ReportTestFixtures.largeHTMLDocument(applicationCount: 3).attribution.applications
        )

        for chart in [donut, stack, bars] {
            XCTAssertTrue(chart.hasPrefix(#"<svg class="chart""#))
            XCTAssertTrue(chart.contains(#"role="img""#))
            XCTAssertTrue(chart.contains("<title>"))
            XCTAssertTrue(chart.contains("<desc>"))
            XCTAssertFalse(chart.contains("<script"))
        }
        XCTAssertTrue(donut.contains(#"stroke-dasharray="40.000 60.000""#))
        XCTAssertTrue(stack.contains(#"width="288.000""#))
        XCTAssertTrue(bars.contains("Application 000"))
    }

    func testEmptyApplicationChartHasTextAlternative() {
        let output = HTMLCharts().applicationBars([])

        XCTAssertTrue(output.contains("No application storage"))
        XCTAssertTrue(output.contains(#"role="img""#))
    }
}
