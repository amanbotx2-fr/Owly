import XCTest

@testable import StorageCore

final class ExplanationTests: XCTestCase {
    func testCodableEqualityHashingIdentityAndJSON() throws {
        let explanation = ModelFixtures.explanation()
        let json = try assertCodableRoundTrip(explanation)
        let changed = Explanation(
            path: explanation.path,
            owner: explanation.owner,
            purpose: explanation.purpose,
            riskLevel: explanation.riskLevel,
            removalImpact: explanation.removalImpact,
            confidence: 0.5
        )

        XCTAssertEqual(json["owner"] as? String, "Xcode")
        XCTAssertEqual(json["confidence"] as? Double, 0.98)
        XCTAssertEqual(explanation.id, explanation.path)
        assertDistinctHashableValues(explanation, changed)
    }
}
