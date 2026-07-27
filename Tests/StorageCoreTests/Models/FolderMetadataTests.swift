import XCTest

@testable import StorageCore

final class FolderMetadataTests: XCTestCase {
    func testCodableEqualityHashingAndJSON() throws {
        let metadata = ModelFixtures.folderMetadata()
        let json = try assertCodableRoundTrip(metadata)
        let changed = FolderMetadata(
            sizeInBytes: metadata.sizeInBytes,
            fileCount: metadata.fileCount + 1,
            folderCount: metadata.folderCount,
            creationDate: metadata.creationDate,
            modificationDate: metadata.modificationDate,
            isHidden: metadata.isHidden,
            isSymbolicLink: metadata.isSymbolicLink
        )

        XCTAssertEqual((json["fileCount"] as? NSNumber)?.uint64Value, 1)
        XCTAssertEqual((json["folderCount"] as? NSNumber)?.uint64Value, 0)
        assertDistinctHashableValues(metadata, changed)
    }
}
