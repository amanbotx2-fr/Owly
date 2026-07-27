import XCTest

@testable import StorageCore

final class ReportTests: XCTestCase {
    func testCodableEqualityHashingIdentityAndJSON() throws {
        let report = ModelFixtures.report()
        let json = try assertCodableRoundTrip(report)
        let changed = Report(
            id: report.id,
            title: "Changed title",
            generatedAt: report.generatedAt,
            scanResult: report.scanResult,
            intelligenceResult: report.intelligenceResult,
            cleanupPlan: report.cleanupPlan
        )

        XCTAssertEqual(json["title"] as? String, "Owly Storage Report")
        XCTAssertNotNil(json["scanResult"])
        XCTAssertNotNil(json["intelligenceResult"])
        XCTAssertNotNil(json["cleanupPlan"])
        XCTAssertEqual(report.id, ModelFixtures.identifier(6))
        assertDistinctHashableValues(report, changed)
    }

    func testOptionalAnalysisDataRoundTripsWhenAbsent() throws {
        let report = Report(
            id: ModelFixtures.identifier(7),
            title: "Scan-only Report",
            generatedAt: ModelFixtures.timestamp,
            scanResult: ModelFixtures.scanResult()
        )
        let decoded = try JSONDecoder().decode(
            Report.self,
            from: JSONEncoder().encode(report)
        )

        XCTAssertEqual(decoded, report)
        XCTAssertNil(decoded.intelligenceResult)
        XCTAssertNil(decoded.cleanupPlan)
    }
}
