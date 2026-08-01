import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class ScanCommandTests: XCTestCase {
    func testDefaultPathUsesInjectedCurrentDirectory() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.populatedResult())
        )
        let cli = makeScanCLI(scanner: scanner)

        let execution = try execute(cli, arguments: ["scan", "--quiet"])
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(receivedURLs.map(\.path), ["/fixture"])
        XCTAssertTrue(execution.output.contains("path=/fixture"))
    }

    func testCustomPositionalPathResolvesRelativeToCurrentDirectory() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(
                ScanCommandFixtures.populatedResult(path: "/workspace/project")
            )
        )
        let cli = makeScanCLI(
            scanner: scanner,
            currentDirectory: URL(fileURLWithPath: "/workspace", isDirectory: true)
        )

        let execution = try execute(
            cli,
            arguments: ["scan", "project", "--quiet"]
        )
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(receivedURLs.map(\.path), ["/workspace/project"])
        XCTAssertTrue(execution.output.contains("path=/workspace/project"))
    }

    func testJSONOutputMatchesStableVersionOneSnapshot() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.populatedResult())
        )
        let cli = makeScanCLI(
            scanner: scanner,
            rules: [ScanCommandFixtures.safeRule()]
        )

        let execution = try execute(
            cli,
            arguments: ["scan", "/fixture", "--json"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        let expectedJSON = [
            #"{"command":"scan","durations":{"analysisSeconds":1.25,"scanSeconds":0.75},"#,
            #""highestRisk":"safe","nodes":{"analyzed":1,"files":2,"folders":2,"#,
            #""total":4,"unexplained":3},"path":"/fixture","recommendations":{"keep":0,"#,
            #""requiresManualVerification":0,"review":0,"safeToClean":1,"systemManaged":0,"#,
            #""total":1},"schemaVersion":1,"storage":{"logicalBytes":150,"recoverableBytes":100,"#,
            #""volumeCapacityBytes":1000,"volumeFreeBytes":250,"volumeUsedBytes":750}}"#,
        ].joined()
        XCTAssertEqual(
            execution.output,
            expectedJSON
        )

        let decoded = try JSONDecoder().decode(
            ScanCommandOutput.self,
            from: Data(execution.output.utf8)
        )
        XCTAssertEqual(decoded.schemaVersion, 1)
        XCTAssertEqual(decoded.command, "scan")
        XCTAssertEqual(decoded.storage.recoverableBytes, 100)
    }

    func testTerminalOutputContainsCompleteSummary() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.populatedResult())
        )
        let cli = makeScanCLI(
            scanner: scanner,
            rules: [ScanCommandFixtures.safeRule()]
        )

        let execution = try execute(cli, arguments: ["scan", "/fixture"])

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("Owly Scan"))
        XCTAssertTrue(execution.output.contains("Path"))
        XCTAssertTrue(execution.output.contains("/fixture"))
        XCTAssertTrue(execution.output.contains("Duration"))
        XCTAssertTrue(execution.output.contains("1.25 s"))
        XCTAssertTrue(execution.output.contains("Logical size"))
        XCTAssertTrue(execution.output.contains("150 B"))
        XCTAssertTrue(execution.output.contains("Total"))
        XCTAssertTrue(execution.output.contains("Analyzed"))
        XCTAssertTrue(execution.output.contains("Recoverable"))
        XCTAssertTrue(execution.output.contains("100 B"))
        XCTAssertTrue(execution.output.contains("Safe to clean"))
        XCTAssertTrue(execution.output.contains("Highest risk"))
        XCTAssertTrue(execution.output.contains("Safe"))
        XCTAssertTrue(execution.output.contains("Storage Intelligence Summary"))
        XCTAssertTrue(execution.output.contains("Applications Detected"))
        XCTAssertTrue(execution.output.contains("Fixture Tool"))
        XCTAssertTrue(execution.output.contains("Matched rules"))
        XCTAssertTrue(execution.output.contains("Recognized nodes"))
        XCTAssertTrue(execution.output.contains("Coverage"))
        XCTAssertTrue(execution.output.contains("Top Applications by Storage"))
        XCTAssertTrue(execution.output.contains("Most Common Rule Matches"))
        XCTAssertTrue(execution.output.contains("fixture-cache  1 match"))
        XCTAssertTrue(execution.output.contains("Application Attribution"))
        XCTAssertTrue(execution.output.contains("Largest Recoverable Applications"))
        XCTAssertFalse(execution.output.contains("Recommendation Explanations"))
    }

    func testProgressIsDisplayedAndClearedForTerminalMode() throws {
        let progressWriter = RecordingScanProgressWriter()
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.populatedResult())
        )
        let cli = makeScanCLI(
            scanner: scanner,
            progressWriter: progressWriter
        )

        let execution = try execute(cli, arguments: ["scan"])

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(progressWriter.snapshots, ScanCommandFixtures.progressSnapshots)
        XCTAssertEqual(progressWriter.finishCount, 1)
    }

    func testQuietModeSuppressesProgressAndUsesOneCompleteLine() throws {
        let progressWriter = RecordingScanProgressWriter()
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.populatedResult())
        )
        let cli = makeScanCLI(
            scanner: scanner,
            rules: [ScanCommandFixtures.safeRule()],
            progressWriter: progressWriter
        )

        let execution = try execute(
            cli,
            arguments: ["scan", "--quiet", "--no-color"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertFalse(execution.output.contains("\n"))
        XCTAssertFalse(execution.output.contains("Storage Intelligence Summary"))
        XCTAssertTrue(execution.output.contains("logical=150 B"))
        XCTAssertTrue(execution.output.contains("nodes=4"))
        XCTAssertTrue(execution.output.contains("analyzed=1"))
        XCTAssertTrue(execution.output.contains("recoverable=100 B"))
        XCTAssertTrue(execution.output.contains("highest-risk=safe"))
        XCTAssertEqual(progressWriter.snapshots, [])
        XCTAssertEqual(progressWriter.finishCount, 0)
    }

    func testVerboseModeAddsDiagnosticSummary() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.populatedResult())
        )
        let cli = makeScanCLI(scanner: scanner)

        let execution = try execute(
            cli,
            arguments: ["scan", "--verbose"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("Scan duration"))
        XCTAssertTrue(execution.output.contains("750 ms"))
        XCTAssertTrue(execution.output.contains("Files"))
        XCTAssertTrue(execution.output.contains("Folders"))
        XCTAssertTrue(execution.output.contains("Unexplained"))
        XCTAssertTrue(execution.output.contains("4"))
        XCTAssertTrue(execution.output.contains("Volume capacity"))
        XCTAssertTrue(execution.output.contains("1000 B"))
        XCTAssertTrue(execution.output.contains("Recommendation Explanations"))
        XCTAssertTrue(execution.output.contains("None"))
    }

    func testVerboseModeIncludesRuleBackedRecommendationExplanations() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.populatedResult())
        )
        let cli = makeScanCLI(
            scanner: scanner,
            rules: [ScanCommandFixtures.safeRule()]
        )

        let execution = try execute(
            cli,
            arguments: ["scan", "--verbose", "--no-color"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("Recommendation Explanations"))
        XCTAssertTrue(execution.output.contains("Fixture Tool"))
        XCTAssertTrue(execution.output.contains("/fixture/cache"))
        XCTAssertTrue(execution.output.contains("fixture-cache"))
        XCTAssertTrue(execution.output.contains("Safe to Clean"))
        XCTAssertTrue(execution.output.contains("Low"))
        XCTAssertTrue(execution.output.contains("100%"))
        XCTAssertTrue(execution.output.contains("100 B"))
        XCTAssertTrue(
            execution.output.contains("The fixture tool recreates this cache.")
        )
    }

}

extension ScanCommandTests {
    func testInvalidPathMapsToNoInputExitCode() throws {
        let progressWriter = RecordingScanProgressWriter()
        let scanner = ScanCommandScannerStub(
            behavior: .failure(.itemNotFound(path: "/missing"))
        )
        let cli = makeScanCLI(
            scanner: scanner,
            progressWriter: progressWriter
        )

        let execution = try execute(
            cli,
            arguments: ["scan", "/missing"]
        )

        XCTAssertEqual(execution.exitCode, .noInput)
        XCTAssertTrue(execution.output.contains("Error: Path not found"))
        XCTAssertTrue(execution.output.contains("/missing"))
        XCTAssertTrue(execution.output.contains("Suggestions:"))
        XCTAssertFalse(execution.output.contains("ScannerError"))
        XCTAssertEqual(progressWriter.finishCount, 1)
    }

    func testPermissionDeniedMapsToNoPermissionExitCode() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .failure(.permissionDenied(path: "/protected"))
        )
        let cli = makeScanCLI(scanner: scanner)

        let execution = try execute(
            cli,
            arguments: ["scan", "/protected", "--json"]
        )

        XCTAssertEqual(execution.exitCode, .noPermission)
        let expectedJSON =
            #"{"fields":{"exitCode":"77"},"message":"Permission was denied while reading: "#
            + #"/protected","status":"failure"}"#
        XCTAssertEqual(
            execution.output,
            expectedJSON
        )
        XCTAssertFalse(execution.output.contains("StorageCore."))
    }

    func testRepeatedJSONExecutionIsDeterministic() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.populatedResult())
        )
        let clock = ScanTestClock(durations: [1.25, 1.25])
        let cli = makeScanCLI(
            scanner: scanner,
            rules: [ScanCommandFixtures.safeRule()],
            clock: clock
        )

        let first = try execute(cli, arguments: ["scan", "--json"])
        let second = try execute(cli, arguments: ["scan", "--json"])

        XCTAssertEqual(first, second)
    }

    func testEmptyDirectoryProducesZeroSizeSummary() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.emptyResult())
        )
        let cli = makeScanCLI(
            scanner: scanner,
            currentDirectory: URL(fileURLWithPath: "/empty", isDirectory: true)
        )

        let execution = try execute(cli, arguments: ["scan", "--json"])
        let output = try decodeOutput(execution)

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(output.storage.logicalBytes, 0)
        XCTAssertEqual(output.storage.recoverableBytes, 0)
        XCTAssertEqual(output.nodes.total, 1)
        XCTAssertEqual(output.nodes.analyzed, 0)
        XCTAssertEqual(output.nodes.unexplained, 1)
        XCTAssertEqual(output.highestRisk, .none)
    }

    func testLargeSyntheticTreeCompletesThroughStorageEngine() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(
                ScanCommandFixtures.largeResult(fileCount: 2_000)
            ),
            progressSnapshots: []
        )
        let cli = makeScanCLI(
            scanner: scanner,
            currentDirectory: URL(fileURLWithPath: "/large", isDirectory: true)
        )

        let execution = try execute(cli, arguments: ["scan", "--json"])
        let output = try decodeOutput(execution)

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(output.nodes.total, 2_001)
        XCTAssertEqual(output.nodes.files, 2_000)
        XCTAssertEqual(output.nodes.unexplained, 2_001)
        XCTAssertEqual(output.storage.logicalBytes, 2_000)
    }

    func testConflictingPathsReturnUsageExitCodeWithoutScanning() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.populatedResult())
        )
        let cli = makeScanCLI(scanner: scanner)

        let execution = try execute(
            cli,
            arguments: [
                "scan",
                "/first",
                "--path",
                "/second",
            ]
        )
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(execution.exitCode, .usage)
        XCTAssertTrue(
            execution.output.contains(
                "Specify a scan path either positionally or with --path."
            )
        )
        XCTAssertEqual(receivedURLs, [])
    }
}

private extension ScanCommandTests {
    func execute(
        _ cli: OwlyCLI,
        arguments: [String]
    ) throws -> CLIExecution {
        try waitForCLIResult {
            await cli.run(arguments: arguments)
        }
    }

    func decodeOutput(_ execution: CLIExecution) throws -> ScanCommandOutput {
        try JSONDecoder().decode(
            ScanCommandOutput.self,
            from: Data(execution.output.utf8)
        )
    }
}
