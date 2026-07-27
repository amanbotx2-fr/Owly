import XCTest

@testable import StorageCore

final class RecommendationTests: XCTestCase {
    func testCodableEqualityHashingIdentityAndJSON() throws {
        let recommendation = ModelFixtures.recommendation()
        let json = try assertCodableRoundTrip(recommendation)
        let changed = Recommendation(
            id: recommendation.id,
            title: recommendation.title,
            details: recommendation.details,
            path: recommendation.path,
            riskLevel: .critical,
            removalImpact: recommendation.removalImpact,
            estimatedRecoverableBytes: recommendation.estimatedRecoverableBytes
        )

        XCTAssertEqual(json["riskLevel"] as? String, "review")
        XCTAssertEqual(
            (json["estimatedRecoverableBytes"] as? NSNumber)?.uint64Value,
            4_096
        )
        XCTAssertEqual(recommendation.id, ModelFixtures.identifier(2))
        assertDistinctHashableValues(recommendation, changed)
    }
}
