import Foundation
import XCTest

@testable import StorageCore

final class FolderAggregatorTests: XCTestCase {
    func testAggregatesDirectAndRecursiveChildTotals() throws {
        let file = ScanNode(
            path: "/root/file",
            name: "file",
            content: .file(FileMetadata(sizeInBytes: 10))
        )
        let folder = ScanNode(
            path: "/root/folder",
            name: "folder",
            content: .folder(
                FolderMetadata(
                    sizeInBytes: 20,
                    fileCount: 2,
                    folderCount: 1
                )
            )
        )
        let timestamp = Date(timeIntervalSince1970: 1_700_000_000)
        let baseMetadata = FolderMetadata(
            sizeInBytes: 0,
            fileCount: 0,
            folderCount: 0,
            creationDate: timestamp,
            modificationDate: timestamp,
            isHidden: true,
            isSymbolicLink: false
        )

        let result = try FolderAggregator().aggregate(
            path: "/root",
            children: [file, folder],
            baseMetadata: baseMetadata
        )

        XCTAssertEqual(result.sizeInBytes, 30)
        XCTAssertEqual(result.fileCount, 3)
        XCTAssertEqual(result.folderCount, 2)
        XCTAssertEqual(result.creationDate, timestamp)
        XCTAssertTrue(result.isHidden)
    }

    func testDetectsAggregateOverflow() throws {
        let first = ScanNode(
            path: "/root/first",
            name: "first",
            content: .file(FileMetadata(sizeInBytes: UInt64.max))
        )
        let second = ScanNode(
            path: "/root/second",
            name: "second",
            content: .file(FileMetadata(sizeInBytes: 1))
        )
        let baseMetadata = FolderMetadata(
            sizeInBytes: 0,
            fileCount: 0,
            folderCount: 0
        )

        XCTAssertThrowsError(
            try FolderAggregator().aggregate(
                path: "/root",
                children: [first, second],
                baseMetadata: baseMetadata
            )
        ) { error in
            XCTAssertEqual(error as? ScannerError, .arithmeticOverflow(path: "/root"))
        }
    }
}
