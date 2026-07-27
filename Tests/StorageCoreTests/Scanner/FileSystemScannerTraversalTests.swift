import Foundation
import XCTest

@testable import StorageCore

final class FileSystemScannerTraversalTests: XCTestCase {
    func testScansSmallDirectory() throws {
        let directory = try ScannerTestDirectory()
        try directory.createFile(at: "sample.bin", size: 17)
        let rootURL = directory.url

        let result = try waitForAsyncResult {
            try await FileSystemScanner().scan(at: rootURL)
        }
        let rootMetadata = try folderMetadata(in: result.root)
        let fileNode = try child(named: "sample.bin", in: result.root)
        let file = try fileMetadata(in: fileNode)

        XCTAssertEqual(file.sizeInBytes, 17)
        XCTAssertEqual(rootMetadata.sizeInBytes, 17)
        XCTAssertEqual(rootMetadata.fileCount, 1)
        XCTAssertEqual(rootMetadata.folderCount, 0)
        XCTAssertEqual(result.summary.scannedSizeInBytes, 17)
        XCTAssertEqual(result.summary.fileCount, 1)
        XCTAssertEqual(result.summary.folderCount, 1)
        XCTAssertGreaterThan(result.summary.totalCapacityInBytes, 0)
        XCTAssertGreaterThanOrEqual(result.durationInSeconds, 0)
    }

    func testScansSingleFileRoot() throws {
        let directory = try ScannerTestDirectory()
        let fileURL = try directory.createFile(at: "single.dat", size: 23)

        let result = try waitForAsyncResult {
            try await FileSystemScanner().scan(at: fileURL)
        }
        let metadata = try fileMetadata(in: result.root)

        XCTAssertEqual(result.root.path, fileURL.path)
        XCTAssertEqual(metadata.sizeInBytes, 23)
        XCTAssertEqual(result.summary.scannedSizeInBytes, 23)
        XCTAssertEqual(result.summary.fileCount, 1)
        XCTAssertEqual(result.summary.folderCount, 0)
    }

    func testScansNestedDirectoryRecursively() throws {
        let directory = try ScannerTestDirectory()
        try directory.createFile(at: "root.dat", size: 3)
        try directory.createFile(at: "nested/child.dat", size: 5)
        try directory.createFile(at: "nested/deeper/grandchild.dat", size: 7)
        let rootURL = directory.url

        let result = try waitForAsyncResult {
            try await FileSystemScanner().scan(at: rootURL)
        }
        let rootMetadata = try folderMetadata(in: result.root)
        let nested = try child(named: "nested", in: result.root)
        let nestedMetadata = try folderMetadata(in: nested)

        XCTAssertEqual(rootMetadata.sizeInBytes, 15)
        XCTAssertEqual(rootMetadata.fileCount, 3)
        XCTAssertEqual(rootMetadata.folderCount, 2)
        XCTAssertEqual(nestedMetadata.sizeInBytes, 12)
        XCTAssertEqual(nestedMetadata.fileCount, 2)
        XCTAssertEqual(nestedMetadata.folderCount, 1)
        XCTAssertEqual(result.summary.folderCount, 3)
    }

    func testEmptyFolderProducesZeroTotals() throws {
        let directory = try ScannerTestDirectory()
        let rootURL = directory.url

        let result = try waitForAsyncResult {
            try await FileSystemScanner().scan(at: rootURL)
        }
        let metadata = try folderMetadata(in: result.root)

        XCTAssertTrue(result.root.children.isEmpty)
        XCTAssertEqual(metadata.sizeInBytes, 0)
        XCTAssertEqual(metadata.fileCount, 0)
        XCTAssertEqual(metadata.folderCount, 0)
        XCTAssertEqual(result.summary.scannedSizeInBytes, 0)
        XCTAssertEqual(result.summary.folderCount, 1)
    }

    func testHiddenFilesRespectConfiguration() throws {
        let directory = try ScannerTestDirectory()
        try directory.createFile(at: "visible.dat", size: 5)
        try directory.createFile(at: ".hidden.dat", size: 11)
        let rootURL = directory.url

        let defaultResult = try waitForAsyncResult {
            try await FileSystemScanner().scan(at: rootURL)
        }
        let inclusiveResult = try waitForAsyncResult {
            try await FileSystemScanner().scan(
                at: rootURL,
                configuration: ScannerConfiguration(includeHiddenFiles: true)
            )
        }

        XCTAssertEqual(defaultResult.root.children.map(\.name), ["visible.dat"])
        XCTAssertEqual(defaultResult.summary.scannedSizeInBytes, 5)
        XCTAssertEqual(
            Set(inclusiveResult.root.children.map(\.name)), ["visible.dat", ".hidden.dat"])
        XCTAssertEqual(inclusiveResult.summary.scannedSizeInBytes, 16)
    }

    func testMaximumDepthAndExcludedPathsLimitDiscovery() throws {
        let directory = try ScannerTestDirectory()
        try directory.createFile(at: "root.dat", size: 2)
        try directory.createFile(at: "boundary/nested.dat", size: 3)
        let excluded = try directory.createDirectory(at: "excluded")
        try directory.createFile(at: "excluded/ignored.dat", size: 7)
        let rootURL = directory.url
        let configuration = ScannerConfiguration(
            maximumDepth: 1,
            excludedPaths: [excluded]
        )

        let result = try waitForAsyncResult {
            try await FileSystemScanner().scan(
                at: rootURL,
                configuration: configuration
            )
        }
        let boundary = try child(named: "boundary", in: result.root)

        XCTAssertEqual(Set(result.root.children.map(\.name)), ["root.dat", "boundary"])
        XCTAssertTrue(boundary.children.isEmpty)
        XCTAssertEqual(result.summary.scannedSizeInBytes, 2)
        XCTAssertEqual(result.summary.fileCount, 1)
        XCTAssertEqual(result.summary.folderCount, 2)
    }

    func testBrokenSymbolicLinkIsSafeUnlessFollowingLinks() throws {
        let directory = try ScannerTestDirectory()
        let missing = directory.url.appendingPathComponent("missing")
        try directory.createSymbolicLink(at: "broken-link", destination: missing)
        let rootURL = directory.url

        let result = try waitForAsyncResult {
            try await FileSystemScanner().scan(at: rootURL)
        }
        let linkNode = try child(named: "broken-link", in: result.root)
        let linkMetadata = try fileMetadata(in: linkNode)

        XCTAssertTrue(linkMetadata.isSymbolicLink)
        XCTAssertEqual(linkMetadata.sizeInBytes, 0)

        do {
            _ = try waitForAsyncResult {
                try await FileSystemScanner().scan(
                    at: rootURL,
                    configuration: ScannerConfiguration(followSymlinks: true)
                )
            }
            XCTFail("Expected a followed broken symbolic link to fail")
        } catch let error as ScannerError {
            XCTAssertEqual(
                error,
                .brokenSymbolicLink(path: linkNode.path)
            )
        }
    }

    func testBrokenSymbolicLinkCanBeScannedAsRootWithoutFollowing() throws {
        let directory = try ScannerTestDirectory()
        let missing = directory.url.appendingPathComponent("missing")
        let link = try directory.createSymbolicLink(at: "broken-root", destination: missing)

        let result = try waitForAsyncResult {
            try await FileSystemScanner().scan(at: link)
        }
        let metadata = try fileMetadata(in: result.root)

        XCTAssertTrue(metadata.isSymbolicLink)
        XCTAssertEqual(metadata.sizeInBytes, 0)
        XCTAssertEqual(result.summary.fileCount, 1)
        XCTAssertEqual(result.summary.folderCount, 0)
        XCTAssertEqual(result.summary.scannedSizeInBytes, 0)
    }

    func testFollowsDirectorySymbolicLinkWithoutEscapingItsPathIdentity() throws {
        let scanDirectory = try ScannerTestDirectory()
        let destinationDirectory = try ScannerTestDirectory()
        try destinationDirectory.createFile(at: "linked.dat", size: 19)
        try scanDirectory.createSymbolicLink(
            at: "linked-folder",
            destination: destinationDirectory.url
        )
        let rootURL = scanDirectory.url

        let result = try waitForAsyncResult {
            try await FileSystemScanner().scan(
                at: rootURL,
                configuration: ScannerConfiguration(followSymlinks: true)
            )
        }
        let linkNode = try child(named: "linked-folder", in: result.root)
        let linkMetadata = try folderMetadata(in: linkNode)

        XCTAssertTrue(linkMetadata.isSymbolicLink)
        XCTAssertEqual(linkMetadata.sizeInBytes, 19)
        XCTAssertEqual(linkMetadata.fileCount, 1)
        XCTAssertEqual(linkNode.children.first?.path, linkNode.path + "/linked.dat")
    }

    func testFollowedSymbolicLinkCycleTerminatesAtAncestor() throws {
        let directory = try ScannerTestDirectory()
        try directory.createDirectory(at: "nested")
        try directory.createSymbolicLink(
            at: "nested/back-to-root",
            destination: directory.url
        )
        let rootURL = directory.url

        let result = try waitForAsyncResult {
            try await FileSystemScanner().scan(
                at: rootURL,
                configuration: ScannerConfiguration(followSymlinks: true)
            )
        }
        let nested = try child(named: "nested", in: result.root)
        let cycle = try child(named: "back-to-root", in: nested)
        let cycleMetadata = try folderMetadata(in: cycle)

        XCTAssertTrue(cycleMetadata.isSymbolicLink)
        XCTAssertTrue(cycle.children.isEmpty)
        XCTAssertEqual(result.summary.fileCount, 0)
        XCTAssertEqual(result.summary.folderCount, 3)
    }
}
