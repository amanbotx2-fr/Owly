import XCTest

@testable import StorageCore

final class CleanupPlanTests: XCTestCase {
    func testCodableEqualityHashingIdentityAndJSON() throws {
        let plan = ModelFixtures.cleanupPlan()
        let json = try assertCodableRoundTrip(plan)
        let items = try XCTUnwrap(json["items"] as? [[String: Any]])
        let changed = CleanupPlan(
            id: plan.id,
            createdAt: plan.createdAt,
            items: plan.items,
            estimatedRecoverableBytes: plan.estimatedRecoverableBytes,
            isDryRun: false
        )

        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?["riskLevel"] as? String, "safe")
        XCTAssertEqual(json["isDryRun"] as? Bool, true)
        XCTAssertEqual(plan.id, ModelFixtures.identifier(4))
        XCTAssertEqual(plan.items.first?.id, ModelFixtures.identifier(3))
        assertDistinctHashableValues(plan, changed)
    }
}
