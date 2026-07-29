import Foundation
import XCTest

@testable import StorageCLI

final class CleanCommandTests: XCTestCase {
    func testDefaultAndExplicitDryRunNeverTouchFilesystem() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .success(CleanCommandFixtures.scanResult()),
                .success(CleanCommandFixtures.scanResult()),
            ]
        )
        let fileSystem = CleanupFileSystemStub(
            existingPaths: Set(CleanCommandFixtures.eligiblePaths)
        )
        let cli = makeCleanCLI(scanner: scanner, fileSystem: fileSystem)

        let implicit = try executeOutput(cli, arguments: ["clean"])
        let explicit = try executeOutput(
            cli,
            arguments: ["clean", "--dry-run"]
        )
        let checks = try waitForCLIResult {
            await fileSystem.existenceChecks()
        }
        let removals = try waitForCLIResult {
            await fileSystem.removals()
        }

        XCTAssertEqual(implicit, explicit)
        XCTAssertEqual(implicit.mode, .dryRun)
        XCTAssertNil(implicit.execution)
        XCTAssertEqual(implicit.plan.itemCount, 3)
        XCTAssertEqual(checks, [])
        XCTAssertEqual(removals, [])
    }

    func testApplyAnalyzesTwiceAndDeletesRevalidatedItems() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .success(CleanCommandFixtures.scanResult()),
                .success(CleanCommandFixtures.scanResult()),
            ]
        )
        let fileSystem = CleanupFileSystemStub(
            existingPaths: Set(CleanCommandFixtures.eligiblePaths)
        )
        let cli = makeCleanCLI(scanner: scanner, fileSystem: fileSystem)

        let output = try executeOutput(
            cli,
            arguments: ["clean", "--apply"]
        )
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }
        let removals = try waitForCLIResult {
            await fileSystem.removals()
        }

        XCTAssertEqual(output.mode, .apply)
        XCTAssertEqual(output.execution?.deletedCount, 3)
        XCTAssertEqual(output.execution?.recoveredBytes, 900)
        XCTAssertEqual(receivedURLs.map(\.path), ["/workspace", "/workspace"])
        XCTAssertEqual(removals, CleanCommandFixtures.eligiblePaths)
    }

    func testApplySkipsOnlyStaleItemsAndContinuesSafeItems() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .success(CleanCommandFixtures.scanResult()),
                .success(
                    CleanCommandFixtures.scanResult(
                        includeCache: false,
                        includeZeta: false
                    )
                ),
            ]
        )
        let fileSystem = CleanupFileSystemStub(
            existingPaths: [
                CleanCommandFixtures.alphaPath,
                CleanCommandFixtures.zetaPath,
            ]
        )

        let output = try executeOutput(
            makeCleanCLI(scanner: scanner, fileSystem: fileSystem),
            arguments: ["clean", "--apply"]
        )

        XCTAssertEqual(
            output.execution?.deletedItems.map(\.path),
            [CleanCommandFixtures.alphaPath]
        )
        XCTAssertEqual(
            output.execution?.skippedItems.map(\.reason),
            [.noLongerExists, .noLongerQualifies]
        )
        XCTAssertEqual(output.execution?.failedCount, 0)
    }

    func testApplyReportsPartialFailuresWithoutRawErrors() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .success(CleanCommandFixtures.scanResult()),
                .success(CleanCommandFixtures.scanResult()),
            ]
        )
        let fileSystem = CleanupFileSystemStub(
            existingPaths: Set(CleanCommandFixtures.eligiblePaths),
            failingPaths: [CleanCommandFixtures.cachePath]
        )

        let execution = try execute(
            makeCleanCLI(scanner: scanner, fileSystem: fileSystem),
            arguments: ["clean", "--apply", "--json"]
        )
        let output = try decodeOutput(execution)

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(output.execution?.deletedCount, 2)
        XCTAssertEqual(output.execution?.failedCount, 1)
        XCTAssertEqual(
            output.execution?.failedItems.first?.reason,
            .deletionFailed
        )
        XCTAssertFalse(execution.output.contains("StubError"))
        XCTAssertFalse(execution.output.contains("NSCocoaError"))
    }

    func testEmptyPlanIsSuccessfulInDryRunAndApplyModes() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .success(CleanCommandFixtures.emptyScanResult()),
                .success(CleanCommandFixtures.emptyScanResult()),
                .success(CleanCommandFixtures.emptyScanResult()),
            ]
        )
        let fileSystem = CleanupFileSystemStub(existingPaths: [])
        let cli = makeCleanCLI(scanner: scanner, fileSystem: fileSystem)

        let dryRun = try executeOutput(cli, arguments: ["clean"])
        let apply = try executeOutput(
            cli,
            arguments: ["clean", "--apply"]
        )

        XCTAssertEqual(dryRun.plan.itemCount, 0)
        XCTAssertNil(dryRun.execution)
        XCTAssertEqual(apply.plan.itemCount, 0)
        XCTAssertEqual(apply.execution?.deletedCount, 0)
        XCTAssertEqual(apply.execution?.recoveredBytes, 0)
    }

    func testJSONOutputMatchesStableVersionOneSnapshot() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [.success(CleanCommandFixtures.scanResult())]
        )
        let fileSystem = CleanupFileSystemStub(existingPaths: [])

        let execution = try execute(
            makeCleanCLI(scanner: scanner, fileSystem: fileSystem),
            arguments: ["clean", "--json"]
        )
        let expectedJSON = [
            #"{"command":"clean","mode":"dry-run","path":"/workspace","plan":{"#,
            #""estimatedRecoverableBytes":900,"itemCount":3,"items":[{"#,
            #""estimatedRecoverableBytes":100,"path":"/workspace/alpha-cache","reason":"#,
            #""Alpha generated this reproducible cache.","risk":"safe"},{"#,
            #""estimatedRecoverableBytes":500,"path":"/workspace/cache","reason":"#,
            #""Build Tool generated this reproducible cache.","risk":"safe"},{"#,
            #""estimatedRecoverableBytes":300,"path":"/workspace/zeta-cache","reason":"#,
            #""Zeta generated this reproducible cache.","risk":"safe"}]},"recommendation":"#,
            #""safe","schemaVersion":1}"#,
        ].joined()

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(execution.output, expectedJSON)
    }

    func testTerminalQuietAndVerboseOutputUseSharedPresentation() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .success(CleanCommandFixtures.scanResult()),
                .success(CleanCommandFixtures.scanResult()),
                .success(CleanCommandFixtures.scanResult()),
            ]
        )
        let fileSystem = CleanupFileSystemStub(existingPaths: [])
        let cli = makeCleanCLI(scanner: scanner, fileSystem: fileSystem)

        let normal = try execute(cli, arguments: ["clean", "--no-color"])
        let quiet = try execute(cli, arguments: ["clean", "--quiet"])
        let verbose = try execute(cli, arguments: ["clean", "--verbose"])

        XCTAssertTrue(normal.output.hasPrefix("Owly Clean\nℹ Dry run"))
        XCTAssertTrue(normal.output.contains("Planned items"))
        XCTAssertTrue(normal.output.contains("3"))
        XCTAssertTrue(normal.output.contains("Estimated recovery"))
        XCTAssertTrue(normal.output.contains("900 B"))
        XCTAssertFalse(normal.output.contains("Details"))
        XCTAssertEqual(
            quiet.output,
            "mode=dry-run root=/workspace planned=3 recoverableBytes=900"
        )
        XCTAssertTrue(verbose.output.contains("Details"))
        XCTAssertTrue(verbose.output.contains("Risk"))
        XCTAssertTrue(verbose.output.contains("Safe"))
    }

    func testConflictingModesAndUnknownRecommendationReturnUsage() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [.success(CleanCommandFixtures.scanResult())]
        )
        let fileSystem = CleanupFileSystemStub(existingPaths: [])
        let cli = makeCleanCLI(scanner: scanner, fileSystem: fileSystem)

        let conflicting = try execute(
            cli,
            arguments: ["clean", "--dry-run", "--apply"]
        )
        let unsupported = try execute(
            cli,
            arguments: ["clean", "--recommendation", "review"]
        )
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(conflicting.exitCode, .usage)
        XCTAssertTrue(
            conflicting.output.contains(
                "--dry-run and --apply cannot be used together."
            )
        )
        XCTAssertEqual(unsupported.exitCode, .usage)
        XCTAssertTrue(unsupported.output.contains("review"))
        XCTAssertEqual(receivedURLs, [])
    }

    func testPermissionFailureUsesExistingTypedCLIError() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .failure(.permissionDenied(path: "/workspace"))
            ]
        )
        let fileSystem = CleanupFileSystemStub(existingPaths: [])

        let execution = try execute(
            makeCleanCLI(scanner: scanner, fileSystem: fileSystem),
            arguments: ["clean", "--apply", "--json"]
        )

        XCTAssertEqual(execution.exitCode, .noPermission)
        XCTAssertTrue(execution.output.contains("Permission was denied"))
        XCTAssertFalse(execution.output.contains("Suggestions:"))
        XCTAssertFalse(execution.output.contains("ScannerError"))
    }

    func testRepeatedDryRunOutputIsDeterministic() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .success(CleanCommandFixtures.scanResult()),
                .success(CleanCommandFixtures.scanResult()),
            ]
        )
        let fileSystem = CleanupFileSystemStub(existingPaths: [])
        let cli = makeCleanCLI(scanner: scanner, fileSystem: fileSystem)

        let first = try execute(cli, arguments: ["clean", "--json"])
        let second = try execute(cli, arguments: ["clean", "--json"])

        XCTAssertEqual(first, second)
    }
}

private extension CleanCommandTests {
    func execute(
        _ cli: OwlyCLI,
        arguments: [String]
    ) throws -> CLIExecution {
        try waitForCLIResult {
            await cli.run(arguments: arguments)
        }
    }

    func executeOutput(
        _ cli: OwlyCLI,
        arguments: [String]
    ) throws -> CleanCommandOutput {
        try decodeOutput(
            execute(cli, arguments: arguments + ["--json"])
        )
    }

    func decodeOutput(
        _ execution: CLIExecution
    ) throws -> CleanCommandOutput {
        XCTAssertEqual(execution.exitCode, .success)
        return try JSONDecoder().decode(
            CleanCommandOutput.self,
            from: Data(execution.output.utf8)
        )
    }
}
