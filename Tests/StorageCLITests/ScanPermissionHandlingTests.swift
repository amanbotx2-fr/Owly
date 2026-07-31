import StorageCore
import XCTest

@testable import StorageCLI

final class ScanPermissionHandlingTests: XCTestCase {
    func testSkippedDescendantsProduceDeterministicTerminalWarnings() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.warningResult())
        )
        let cli = makeScanCLI(
            scanner: scanner,
            rules: [ScanCommandFixtures.safeRule()]
        )

        let execution = try execute(
            cli,
            arguments: ["scan", "--no-color"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("Owly Scan Warnings"))
        XCTAssertTrue(
            execution.output.contains("⚠ Scan completed with warnings.")
        )
        XCTAssertTrue(execution.output.contains("Skipped Directories"))
        XCTAssertTrue(execution.output.contains("Operation not permitted"))
        XCTAssertTrue(
            execution.output.contains(
                "Grant Full Disk Access for complete coverage."
            )
        )
        let alphaRange = try XCTUnwrap(
            execution.output.range(of: "/fixture/alpha-denied")
        )
        let zetaRange = try XCTUnwrap(
            execution.output.range(of: "/fixture/zeta-denied")
        )
        XCTAssertLessThan(alphaRange.lowerBound, zetaRange.lowerBound)
        XCTAssertFalse(execution.output.contains("Cocoa error code"))
        XCTAssertFalse(execution.output.contains("POSIX error code"))
        XCTAssertFalse(execution.output.contains("FileManager.contentsOfDirectory"))
        XCTAssertTrue(execution.output.contains("Recognized nodes         1"))
        XCTAssertTrue(execution.output.contains("Unknown nodes            3"))
        XCTAssertTrue(execution.output.contains("25.00%"))
    }

    func testVerboseWarningsExposeNativeFilesystemDiagnostics() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.warningResult())
        )
        let cli = makeScanCLI(scanner: scanner)

        let execution = try execute(
            cli,
            arguments: ["scan", "--verbose", "--no-color"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("Permission Diagnostics"))
        XCTAssertTrue(
            execution.output.contains(
                "FileManager.contentsOfDirectory"
                    + "(at:includingPropertiesForKeys:options:)"
            )
        )
        XCTAssertTrue(execution.output.contains("Cocoa error code  257"))
        XCTAssertTrue(execution.output.contains("POSIX error code  1"))
    }

    func testSkippedDescendantsDoNotChangeVersionOneJSONOutput() throws {
        let baselineCLI = makeScanCLI(
            scanner: ScanCommandScannerStub(
                behavior: .success(ScanCommandFixtures.populatedResult())
            ),
            rules: [ScanCommandFixtures.safeRule()]
        )
        let warningCLI = makeScanCLI(
            scanner: ScanCommandScannerStub(
                behavior: .success(ScanCommandFixtures.warningResult())
            ),
            rules: [ScanCommandFixtures.safeRule()]
        )

        let baseline = try execute(
            baselineCLI,
            arguments: ["scan", "--json"]
        )
        let warning = try execute(
            warningCLI,
            arguments: ["scan", "--json"]
        )

        XCTAssertEqual(baseline.exitCode, .success)
        XCTAssertEqual(warning, baseline)
        XCTAssertFalse(warning.output.contains("diagnostics"))
        XCTAssertFalse(warning.output.contains("skipped"))
    }

    func testVerboseRootPermissionFailureIncludesNativeDiagnostics() throws {
        let diagnostic = ScanCommandFixtures.permissionDiagnostic(
            path: "/protected"
        )
        let scanner = ScanCommandScannerStub(
            behavior: .failure(
                .permissionDeniedWithDiagnostics(
                    path: diagnostic.path,
                    diagnostic: diagnostic
                )
            )
        )
        let cli = makeScanCLI(scanner: scanner)

        let execution = try execute(
            cli,
            arguments: ["scan", "/protected", "--verbose", "--no-color"]
        )

        XCTAssertEqual(execution.exitCode, .noPermission)
        XCTAssertTrue(execution.output.contains("Diagnostics:"))
        XCTAssertTrue(execution.output.contains("Cocoa error code: 257"))
        XCTAssertTrue(execution.output.contains("POSIX error code: 1"))
        XCTAssertTrue(
            execution.output.contains(
                "API: FileManager.contentsOfDirectory"
                    + "(at:includingPropertiesForKeys:options:)"
            )
        )
    }
}

private extension ScanPermissionHandlingTests {
    func execute(
        _ cli: OwlyCLI,
        arguments: [String]
    ) throws -> CLIExecution {
        try waitForCLIResult {
            await cli.run(arguments: arguments)
        }
    }
}
