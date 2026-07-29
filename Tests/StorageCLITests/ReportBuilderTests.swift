import XCTest

@testable import StorageCLI

final class ReportBuilderTests: XCTestCase {
    func testBuilderReusesDoctorAggregatesAndSortsRowsByPath() throws {
        let analysis = try ReportTestFixtures.analysis()
        let doctor = DoctorOutputBuilder().build(
            from: analysis,
            analysisDuration: 99
        )
        let document = ReportBuilder().build(
            from: analysis,
            generatedAt: ReportTestFixtures.generatedAt
        )

        XCTAssertEqual(document.storage, doctor.storage)
        XCTAssertEqual(document.health.status, doctor.overallHealth)
        XCTAssertEqual(document.health.score, doctor.healthScore)
        XCTAssertEqual(document.health.warnings, doctor.warnings)
        XCTAssertEqual(document.recommendations, doctor.recommendations)
        XCTAssertEqual(document.risks, doctor.risks)
        XCTAssertEqual(
            document.analyses.map(\.path),
            document.analyses.map(\.path).sorted()
        )
    }

    func testBuilderIncludesOnlySuppliedCleanupPlan() throws {
        let analysis = try ReportTestFixtures.analysis()
        let plan = CleanupPlanner().plan(
            from: analysis,
            isDryRun: true
        )

        let withCleanup = ReportBuilder().build(
            from: analysis,
            cleanupPlan: plan,
            generatedAt: ReportTestFixtures.generatedAt
        )
        let withoutCleanup = ReportBuilder().build(
            from: analysis,
            generatedAt: ReportTestFixtures.generatedAt
        )

        XCTAssertEqual(
            withCleanup.cleanup,
            ReportCleanupSummary(
                itemCount: 3,
                estimatedRecoverableBytes: 900,
                isDryRun: true
            )
        )
        XCTAssertTrue(withCleanup.sections.contains(.cleanupSummary))
        XCTAssertNil(withoutCleanup.cleanup)
        XCTAssertFalse(withoutCleanup.sections.contains(.cleanupSummary))
    }

    func testEmptyAnalysisProducesCompleteZeroSafeReport() throws {
        let analysis = try ReportTestFixtures.analysis(
            scanResult: CleanCommandFixtures.emptyScanResult(),
            rules: []
        )
        let document = ReportBuilder().build(
            from: analysis,
            generatedAt: ReportTestFixtures.generatedAt
        )

        XCTAssertEqual(document.storage.logicalBytes, 0)
        XCTAssertEqual(document.statistics.analyzedNodes, 0)
        XCTAssertEqual(document.analyses, [])
        XCTAssertEqual(document.recommendations.total, 0)
        XCTAssertEqual(document.risks.total, 0)
    }

    func testRepeatedBuildsAreDeterministicAndImmutable() throws {
        let analysis = try ReportTestFixtures.analysis()
        let plan = CleanupPlanner().plan(
            from: analysis,
            isDryRun: true
        )
        let builder = ReportBuilder()

        let first = builder.build(
            from: analysis,
            cleanupPlan: plan,
            generatedAt: ReportTestFixtures.generatedAt
        )
        let second = builder.build(
            from: analysis,
            cleanupPlan: plan,
            generatedAt: ReportTestFixtures.generatedAt
        )

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.schemaVersion, ReportDocument.currentSchemaVersion)
        XCTAssertEqual(first.command, "report")
        XCTAssertEqual(first.metadata.scannedPath, CleanCommandFixtures.rootPath)
    }
}
