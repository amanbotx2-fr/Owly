import Foundation
import XCTest

@testable import StorageCore

final class FileSystemScannerBehaviorTests: XCTestCase {
    func testCancellationStopsAnActiveScan() throws {
        let directory = try ScannerTestDirectory()
        for index in 0..<100 {
            try directory.createFile(at: "item-\(index).dat", size: 8)
        }
        let rootURL = directory.url
        let cancellation = ScannerCancellation()
        let configuration = ScannerConfiguration(maximumConcurrentTasks: 1)

        do {
            _ = try waitForAsyncResult {
                try await FileSystemScanner().scan(
                    at: rootURL,
                    configuration: configuration,
                    cancellation: cancellation,
                    progress: { snapshot in
                        if snapshot.processedFiles == 1 {
                            cancellation.cancel()
                        }
                    }
                )
            }
            XCTFail("Expected cancellation to stop the scan")
        } catch let error as ScannerError {
            XCTAssertEqual(error, .cancelled)
            XCTAssertTrue(cancellation.isCancelled)
        }
    }

    func testProgressSnapshotsReachAccurateFinalTotals() throws {
        let directory = try ScannerTestDirectory()
        try directory.createFile(at: "first.dat", size: 5)
        try directory.createFile(at: "nested/second.dat", size: 7)
        let rootURL = directory.url
        let recorder = ScannerProgressRecorder()

        let result = try waitForAsyncResult {
            try await FileSystemScanner().scan(
                at: rootURL,
                configuration: ScannerConfiguration(maximumConcurrentTasks: 1),
                progress: { recorder.record($0) }
            )
        }
        let snapshots = recorder.snapshots
        let first = try XCTUnwrap(snapshots.first)
        let final = try XCTUnwrap(snapshots.last)

        XCTAssertEqual(first.currentPath, rootURL.path)
        XCTAssertEqual(first.percentage, 0)
        XCTAssertEqual(final.currentPath, rootURL.path)
        XCTAssertEqual(final.percentage, 100)
        XCTAssertEqual(final.processedFiles, result.summary.fileCount)
        XCTAssertEqual(final.processedFolders, result.summary.folderCount)
        XCTAssertEqual(final.bytesScanned, result.summary.scannedSizeInBytes)
        XCTAssertTrue(snapshots.dropFirst().dropLast().allSatisfy { $0.percentage == nil })
    }

    func testLargeDirectoryMaintainsAccurateTotals() throws {
        let directory = try ScannerTestDirectory()
        let fileCount = 512
        let fileSize = 64

        for index in 0..<fileCount {
            try directory.createFile(at: "entry-\(index).bin", size: fileSize)
        }
        let rootURL = directory.url

        let result = try waitForAsyncResult {
            try await FileSystemScanner().scan(
                at: rootURL,
                configuration: ScannerConfiguration(maximumConcurrentTasks: 16)
            )
        }

        XCTAssertEqual(result.root.children.count, fileCount)
        XCTAssertEqual(result.summary.fileCount, UInt64(fileCount))
        XCTAssertEqual(result.summary.scannedSizeInBytes, UInt64(fileCount * fileSize))
        XCTAssertEqual(result.summary.folderCount, 1)
    }

    func testEnclosingTaskCancellationProducesScannerCancellationError() throws {
        let directory = try ScannerTestDirectory()
        try directory.createFile(at: "item.dat", size: 1)
        let rootURL = directory.url

        do {
            _ = try waitForAsyncResult {
                let task = Task {
                    try await FileSystemScanner().scan(at: rootURL)
                }
                task.cancel()
                return try await task.value
            }
            XCTFail("Expected task cancellation to stop the scan")
        } catch let error as ScannerError {
            XCTAssertEqual(error, .cancelled)
        }
    }
}
