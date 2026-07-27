import XCTest

@testable import StorageCore

final class ScanResultTests: XCTestCase {
    func testCodableEqualityHashingIdentityAndJSON() throws {
        let result = ModelFixtures.scanResult()
        let json = try assertCodableRoundTrip(result)
        let changed = ScanResult(
            id: result.id,
            root: result.root,
            summary: result.summary,
            startedAt: result.startedAt,
            completedAt: result.completedAt,
            durationInSeconds: result.durationInSeconds + 1
        )

        XCTAssertEqual(json["id"] as? String, result.id.uuidString)
        XCTAssertEqual(json["durationInSeconds"] as? Double, 2.5)
        XCTAssertEqual(result.id, ModelFixtures.identifier(1))
        assertDistinctHashableValues(result, changed)
    }
}
