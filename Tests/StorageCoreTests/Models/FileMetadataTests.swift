import XCTest

@testable import StorageCore

final class FileMetadataTests: XCTestCase {
    func testCodableEqualityHashingAndJSON() throws {
        let metadata = ModelFixtures.fileMetadata()
        let json = try assertCodableRoundTrip(metadata)
        let changed = FileMetadata(
            sizeInBytes: metadata.sizeInBytes + 1,
            creationDate: metadata.creationDate,
            modificationDate: metadata.modificationDate,
            isHidden: metadata.isHidden,
            isSymbolicLink: metadata.isSymbolicLink
        )

        XCTAssertEqual((json["sizeInBytes"] as? NSNumber)?.uint64Value, 4_096)
        XCTAssertEqual(json["isHidden"] as? Bool, false)
        assertDistinctHashableValues(metadata, changed)
    }
}
