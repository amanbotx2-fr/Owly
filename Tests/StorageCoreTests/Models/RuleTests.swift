import XCTest

@testable import StorageCore

final class RuleTests: XCTestCase {
    func testCodableEqualityHashingIdentityAndJSON() throws {
        let rule = ModelFixtures.rule()
        let json = try assertCodableRoundTrip(rule)
        let pathPatterns = try XCTUnwrap(json["pathPatterns"] as? [String])
        let changed = Rule(
            id: rule.id,
            name: rule.name,
            pathPatterns: rule.pathPatterns + ["~/Library/Caches/Xcode"],
            owner: rule.owner,
            purpose: rule.purpose,
            explanation: rule.explanation,
            riskLevel: rule.riskLevel,
            cleanupStrategy: rule.cleanupStrategy,
            estimatedRecoverableBytes: rule.estimatedRecoverableBytes
        )

        XCTAssertEqual(pathPatterns, ["~/Library/Developer/Xcode/DerivedData/**"])
        XCTAssertEqual(json["riskLevel"] as? String, "safe")
        XCTAssertEqual(rule.id, "xcode-derived-data")
        assertDistinctHashableValues(rule, changed)
    }
}
