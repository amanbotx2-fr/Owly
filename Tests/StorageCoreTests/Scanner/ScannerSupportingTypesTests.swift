import Foundation
import XCTest

@testable import StorageCore

final class ScannerSupportingTypesTests: XCTestCase {
    func testConfigurationCodableRoundTripPreservesOptions() throws {
        let excluded = URL(fileURLWithPath: "/private/tmp/excluded")
        let configuration = ScannerConfiguration(
            maximumDepth: 4,
            followSymlinks: true,
            includeHiddenFiles: true,
            excludedPaths: [excluded],
            maximumConcurrentTasks: 3
        )

        let data = try JSONEncoder().encode(configuration)
        let decoded = try JSONDecoder().decode(ScannerConfiguration.self, from: data)

        XCTAssertEqual(decoded, configuration)
        XCTAssertEqual(decoded.maximumDepth, 4)
        XCTAssertEqual(decoded.excludedPaths, [excluded])
    }

    func testProgressCodableRoundTripPreservesCounters() throws {
        let progress = ScannerProgress(
            currentPath: "/tmp/current",
            processedFiles: 3,
            processedFolders: 2,
            bytesScanned: 1_024,
            percentage: 50
        )

        let data = try JSONEncoder().encode(progress)
        let decoded = try JSONDecoder().decode(ScannerProgress.self, from: data)

        XCTAssertEqual(decoded, progress)
        XCTAssertEqual(decoded.percentage, 50)
    }

    func testCancellationIsThreadSafeAndIdempotent() {
        let cancellation = ScannerCancellation()

        XCTAssertFalse(cancellation.isCancelled)
        cancellation.cancel()
        cancellation.cancel()
        XCTAssertTrue(cancellation.isCancelled)
    }

    func testScannerErrorsAreEquatableAndDescriptive() {
        let error = ScannerError.permissionDenied(path: "/private")

        XCTAssertEqual(error, .permissionDenied(path: "/private"))
        XCTAssertEqual(error.errorDescription, "Permission was denied while reading: /private")
        XCTAssertNotEqual(error, .itemNotFound(path: "/private"))
    }

    func testScannerDiagnosticsPreserveNativeErrorContext() throws {
        let diagnostic = ScannerDiagnostic(
            path: "/protected",
            api: .contentsOfDirectory,
            reason: "Operation not permitted",
            cocoaErrorCode: 257,
            posixErrorCode: 1
        )

        let data = try JSONEncoder().encode(diagnostic)
        let decoded = try JSONDecoder().decode(
            ScannerDiagnostic.self,
            from: data
        )

        XCTAssertEqual(decoded, diagnostic)
        XCTAssertEqual(
            ScannerFileSystemAPI.allCases,
            [
                .attributesOfItem,
                .contentsOfDirectory,
                .attributesOfFileSystem,
                .unknown,
            ]
        )
    }

    func testInvalidConfigurationsReturnTypedErrors() throws {
        let directory = try ScannerTestDirectory()
        let rootURL = directory.url

        do {
            _ = try waitForAsyncResult {
                try await FileSystemScanner().scan(
                    at: rootURL,
                    configuration: ScannerConfiguration(maximumDepth: -1)
                )
            }
            XCTFail("Expected a negative maximum depth to fail")
        } catch let error as ScannerError {
            XCTAssertEqual(
                error,
                .invalidConfiguration(reason: "maximumDepth must be zero or greater")
            )
        }
    }
}
