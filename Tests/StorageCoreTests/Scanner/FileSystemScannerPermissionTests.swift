import Foundation
import XCTest

@testable import StorageCore

final class FileSystemScannerPermissionTests: XCTestCase {
    func testUnreadableDescendantIsRecordedAndDoesNotAbortScan() throws {
        let directory = try ScannerTestDirectory()
        try directory.createDirectory(at: "denied")
        let deniedPath = try enumeratedPath(
            named: "denied",
            in: directory.url
        )
        let scanner = permissionScanner(deniedPaths: [deniedPath])
        let rootURL = directory.url

        let result = try waitForAsyncResult {
            try await scanner.scan(at: rootURL)
        }

        XCTAssertTrue(result.root.children.isEmpty)
        XCTAssertEqual(result.summary.folderCount, 1)
        XCTAssertEqual(
            result.diagnostics,
            [expectedDiagnostic(path: deniedPath)]
        )
    }

    func testUnreadableRootRemainsFatalWithNativeDiagnostics() throws {
        let directory = try ScannerTestDirectory()
        let scanner = permissionScanner(deniedPaths: [directory.url.path])
        let rootURL = directory.url

        do {
            _ = try waitForAsyncResult {
                try await scanner.scan(at: rootURL)
            }
            XCTFail("Expected root permission denial to stop the scan")
        } catch let error as ScannerError {
            guard
                case .permissionDeniedWithDiagnostics(
                    let path,
                    let diagnostic
                ) = error
            else {
                return XCTFail("Expected contextual root permission denial")
            }

            XCTAssertEqual(path, directory.url.path)
            XCTAssertEqual(diagnostic, expectedDiagnostic(path: path))
        }
    }

    func testProtectedPackageIsSkippedWithoutPackageSpecificTraversal() throws {
        let directory = try ScannerTestDirectory()
        try directory.createDirectory(
            at: "Photos Library.photoslibrary"
        )
        let packagePath = try enumeratedPath(
            named: "Photos Library.photoslibrary",
            in: directory.url
        )
        try directory.createFile(at: "readable.dat", size: 7)
        let scanner = permissionScanner(deniedPaths: [packagePath])
        let rootURL = directory.url

        let result = try waitForAsyncResult {
            try await scanner.scan(at: rootURL)
        }

        XCTAssertEqual(result.root.children.map(\.name), ["readable.dat"])
        XCTAssertEqual(result.summary.scannedSizeInBytes, 7)
        XCTAssertEqual(
            result.diagnostics,
            [expectedDiagnostic(path: packagePath)]
        )
    }

    func testMixedReadableAndUnreadableTreePreservesReadableTotals() throws {
        let directory = try ScannerTestDirectory()
        try directory.createDirectory(
            at: "Photo Booth Library"
        )
        try directory.createFile(at: "root.dat", size: 3)
        try directory.createFile(at: "readable/nested.dat", size: 5)
        let deniedPath = try enumeratedPath(
            named: "Photo Booth Library",
            in: directory.url
        )
        let scanner = permissionScanner(deniedPaths: [deniedPath])
        let rootURL = directory.url

        let result = try waitForAsyncResult {
            try await scanner.scan(at: rootURL)
        }

        XCTAssertEqual(
            Set(result.root.children.map(\.name)),
            ["readable", "root.dat"]
        )
        XCTAssertEqual(result.summary.scannedSizeInBytes, 8)
        XCTAssertEqual(result.summary.fileCount, 2)
        XCTAssertEqual(result.summary.folderCount, 2)
        XCTAssertEqual(result.diagnostics.map(\.path), [deniedPath])
    }

    func testPermissionDiagnosticsUseDeterministicPathOrdering() throws {
        let directory = try ScannerTestDirectory()
        try directory.createDirectory(at: "zeta-denied")
        try directory.createDirectory(at: "alpha-denied")
        try directory.createFile(at: "readable.dat", size: 1)
        let zetaPath = try enumeratedPath(
            named: "zeta-denied",
            in: directory.url
        )
        let alphaPath = try enumeratedPath(
            named: "alpha-denied",
            in: directory.url
        )
        let scanner = permissionScanner(
            deniedPaths: [zetaPath, alphaPath]
        )
        let configuration = ScannerConfiguration(
            maximumConcurrentTasks: 8
        )
        let rootURL = directory.url

        for _ in 0..<5 {
            let result = try waitForAsyncResult {
                try await scanner.scan(
                    at: rootURL,
                    configuration: configuration
                )
            }
            XCTAssertEqual(
                result.diagnostics.map(\.path),
                [alphaPath, zetaPath]
            )
        }
    }
}

private extension FileSystemScannerPermissionTests {
    func enumeratedPath(named name: String, in directory: URL) throws -> String {
        let child = try XCTUnwrap(
            FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil
            ).first { $0.lastPathComponent == name }
        )
        return child.path
    }

    func permissionScanner(
        deniedPaths: Set<String>
    ) -> FileSystemScanner {
        let standardizedDeniedPaths = Set(
            deniedPaths.map {
                URL(fileURLWithPath: $0).standardizedFileURL.path
            }
        )
        let enumerator = FileEnumerator { directory, includeHiddenFiles in
            if standardizedDeniedPaths.contains(
                directory.standardizedFileURL.path
            ) {
                throw scannerPermissionError()
            }

            let options: FileManager.DirectoryEnumerationOptions =
                includeHiddenFiles ? [] : [.skipsHiddenFiles]
            return try FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil,
                options: options
            )
        }
        return FileSystemScanner(fileEnumerator: enumerator)
    }

    func expectedDiagnostic(path: String) -> ScannerDiagnostic {
        ScannerDiagnostic(
            path: path,
            api: .contentsOfDirectory,
            reason: "Operation not permitted",
            cocoaErrorCode: CocoaError.Code.fileReadNoPermission.rawValue,
            posixErrorCode: Int(POSIXErrorCode.EPERM.rawValue)
        )
    }
}

private func scannerPermissionError() -> NSError {
    NSError(
        domain: NSCocoaErrorDomain,
        code: CocoaError.Code.fileReadNoPermission.rawValue,
        userInfo: [
            NSUnderlyingErrorKey: NSError(
                domain: NSPOSIXErrorDomain,
                code: Int(POSIXErrorCode.EPERM.rawValue)
            )
        ]
    )
}
