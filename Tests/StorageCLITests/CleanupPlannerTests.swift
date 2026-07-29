import XCTest

@testable import StorageCLI

final class CleanupPlannerTests: XCTestCase {
    func testPlannerSelectsOnlySafeNonoverlappingItems() throws {
        let analysis = try CleanCommandFixtures.analysis()
        let plan = CleanupPlanner().plan(
            from: analysis,
            isDryRun: true
        )

        XCTAssertEqual(
            plan.items.map(\.path),
            CleanCommandFixtures.eligiblePaths
        )
        XCTAssertFalse(
            plan.items.map(\.path).contains(
                CleanCommandFixtures.cacheChildPath
            )
        )
        XCTAssertEqual(plan.estimatedRecoverableBytes, 900)
        XCTAssertTrue(plan.items.allSatisfy { $0.riskLevel == .safe })
    }

    func testPlannerNeverSelectsProtectedOrUnknownNodes() throws {
        let plan = CleanupPlanner().plan(
            from: try CleanCommandFixtures.analysis(),
            isDryRun: true
        )
        let protectedPaths = [
            CleanCommandFixtures.reviewPath,
            CleanCommandFixtures.criticalPath,
            CleanCommandFixtures.systemPath,
            CleanCommandFixtures.manualPath,
            CleanCommandFixtures.unknownPath,
        ]

        for path in protectedPaths {
            XCTAssertFalse(plan.items.map(\.path).contains(path))
        }
    }

    func testPlanIdentityAndTimestampComeFromImmutableAnalysis() throws {
        let analysis = try CleanCommandFixtures.analysis()
        let dryRun = CleanupPlanner().plan(
            from: analysis,
            isDryRun: true
        )
        let apply = CleanupPlanner().plan(
            from: analysis,
            isDryRun: false
        )

        XCTAssertEqual(dryRun.id, analysis.intelligenceResult.id)
        XCTAssertEqual(dryRun.createdAt, analysis.intelligenceResult.generatedAt)
        XCTAssertTrue(dryRun.isDryRun)
        XCTAssertFalse(apply.isDryRun)
        XCTAssertEqual(dryRun.items, apply.items)
    }

    func testEmptyAnalysisProducesEmptyDeterministicPlan() throws {
        let analysis = try CleanCommandFixtures.analysis(
            scanResult: CleanCommandFixtures.emptyScanResult()
        )
        let planner = CleanupPlanner()

        let first = planner.plan(from: analysis, isDryRun: true)
        let second = planner.plan(from: analysis, isDryRun: true)

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.items, [])
        XCTAssertEqual(first.estimatedRecoverableBytes, 0)
    }
}
