import XCTest

@testable import StorageCore

final class StorageSummaryTests: XCTestCase {
    func testCodableEqualityHashingAndJSON() throws {
        let summary = ModelFixtures.storageSummary()
        let json = try assertCodableRoundTrip(summary)
        let changed = StorageSummary(
            totalCapacityInBytes: summary.totalCapacityInBytes,
            usedCapacityInBytes: summary.usedCapacityInBytes,
            freeCapacityInBytes: summary.freeCapacityInBytes,
            scannedSizeInBytes: summary.scannedSizeInBytes + 1,
            fileCount: summary.fileCount,
            folderCount: summary.folderCount
        )

        XCTAssertEqual(
            (json["totalCapacityInBytes"] as? NSNumber)?.uint64Value,
            1_000_000
        )
        XCTAssertEqual((json["scannedSizeInBytes"] as? NSNumber)?.uint64Value, 8_192)
        assertDistinctHashableValues(summary, changed)
    }
}
