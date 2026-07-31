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
            durationInSeconds: result.durationInSeconds + 1,
            diagnostics: [
                ScannerDiagnostic(
                    path: "/protected",
                    api: .contentsOfDirectory,
                    reason: "Operation not permitted",
                    cocoaErrorCode: 257,
                    posixErrorCode: 1
                )
            ]
        )

        XCTAssertEqual(json["id"] as? String, result.id.uuidString)
        XCTAssertEqual(json["durationInSeconds"] as? Double, 2.5)
        XCTAssertNil(json["diagnostics"])
        XCTAssertEqual(result.id, ModelFixtures.identifier(1))
        XCTAssertEqual(result.diagnostics, [])
        XCTAssertEqual(changed.diagnostics.count, 1)
        let changedJSON = try assertCodableRoundTrip(changed)
        XCTAssertEqual(
            (changedJSON["diagnostics"] as? [[String: Any]])?.count,
            1
        )
        assertDistinctHashableValues(result, changed)
    }
}
