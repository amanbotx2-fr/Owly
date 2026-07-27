import XCTest

@testable import StorageCore

final class IntelligenceResultTests: XCTestCase {
    func testCodableEqualityHashingIdentityAndJSON() throws {
        let result = ModelFixtures.intelligenceResult()
        let json = try assertCodableRoundTrip(result)
        let explanations = try XCTUnwrap(json["explanations"] as? [[String: Any]])
        let recommendations = try XCTUnwrap(
            json["recommendations"] as? [[String: Any]]
        )
        let changed = IntelligenceResult(
            id: result.id,
            scanResultID: result.scanResultID,
            generatedAt: result.generatedAt,
            explanations: result.explanations,
            recommendations: result.recommendations,
            unexplainedPaths: []
        )

        XCTAssertEqual(explanations.count, 1)
        XCTAssertEqual(recommendations.count, 1)
        XCTAssertEqual(result.unexplainedPaths, ["/Users/example/Unknown"])
        XCTAssertEqual(result.id, ModelFixtures.identifier(5))
        assertDistinctHashableValues(result, changed)
    }
}
