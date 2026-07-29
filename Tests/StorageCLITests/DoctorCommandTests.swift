import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class DoctorCommandTests: XCTestCase {
    func testDefaultPathUsesInjectedCurrentDirectory() throws {
        let scanner = DoctorCommandScannerStub(
            behavior: .success(DoctorCommandFixtures.healthyResult())
        )
        let cli = makeDoctorCLI(
            scanner: scanner,
            rules: [DoctorCommandFixtures.systemRule(path: "/healthy")],
            currentDirectory: URL(fileURLWithPath: "/healthy", isDirectory: true)
        )

        let execution = try execute(cli, arguments: ["doctor", "--quiet"])
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(receivedURLs.map(\.path), ["/healthy"])
        XCTAssertTrue(execution.output.contains("path=/healthy"))
    }

    func testCustomPathResolvesRelativeToCurrentDirectory() throws {
        let scanner = DoctorCommandScannerStub(
            behavior: .success(
                DoctorCommandFixtures.healthyResult(path: "/workspace/project")
            )
        )
        let cli = makeDoctorCLI(
            scanner: scanner,
            rules: [DoctorCommandFixtures.systemRule(path: "/workspace/project")],
            currentDirectory: URL(fileURLWithPath: "/workspace", isDirectory: true)
        )

        let execution = try execute(
            cli,
            arguments: ["doctor", "project", "--quiet"]
        )
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(receivedURLs.map(\.path), ["/workspace/project"])
    }

    func testHealthyStorageProducesPerfectScore() throws {
        let output = try executeOutput(
            result: DoctorCommandFixtures.healthyResult(),
            rules: [DoctorCommandFixtures.systemRule(path: "/healthy")],
            path: "/healthy"
        )

        XCTAssertEqual(output.overallHealth, .healthy)
        XCTAssertEqual(output.healthScore.value, 100)
        XCTAssertEqual(output.healthScore.penalties.total, 0)
        XCTAssertEqual(output.risks.safe, 1)
        XCTAssertEqual(output.recommendations.systemManaged, 1)
        XCTAssertEqual(output.warnings, [])
    }

    func testNearlyFullStorageProducesCriticalHealth() throws {
        let output = try executeOutput(
            result: DoctorCommandFixtures.nearlyFullResult(),
            rules: [DoctorCommandFixtures.systemRule(path: "/nearly-full")],
            path: "/nearly-full"
        )

        XCTAssertEqual(output.overallHealth, .critical)
        XCTAssertEqual(output.healthScore.value, 70)
        XCTAssertEqual(output.healthScore.penalties.diskFullness, 30)
        XCTAssertEqual(output.storage.volumeUsedPercent, 96)
        XCTAssertEqual(output.warnings.map(\.code), [.diskNearlyFull])
    }

    func testDeveloperWorkstationProducesDeterministicNeedsAttentionReport() throws {
        let output = try executeOutput(
            result: DoctorCommandFixtures.developerResult(),
            rules: DoctorCommandFixtures.developerRules(),
            path: "/developer"
        )

        XCTAssertEqual(output.overallHealth, .needsAttention)
        XCTAssertEqual(output.healthScore.value, 67)
        XCTAssertEqual(
            output.healthScore.penalties,
            DoctorHealthPenaltyOutput(
                criticalRisk: 0,
                reviewRequired: 3,
                unknownOwnership: 10,
                lowConfidence: 10,
                recoverableStorage: 10,
                diskFullness: 0
            )
        )
        XCTAssertEqual(output.storage.recoverableBytes, 400)
        XCTAssertEqual(output.storage.recoverablePercent, 40)
        XCTAssertEqual(output.storage.analyzedNodes, 2)
        XCTAssertEqual(output.storage.unknownNodes, 2)
        XCTAssertEqual(
            output.risks, DoctorRiskSummaryOutput(total: 2, critical: 0, review: 1, safe: 1))
        XCTAssertEqual(output.recommendations.safeToClean, 1)
        XCTAssertEqual(output.recommendations.requiresReview, 1)
        XCTAssertEqual(output.confidence.high, 1)
        XCTAssertEqual(output.confidence.low, 1)
        XCTAssertEqual(
            output.warnings.map(\.code),
            [.unknownOwnership, .lowConfidence, .largeRecoverableOpportunity]
        )
    }

    func testEmptyDirectoryIsReportedWithoutInventingFindings() throws {
        let output = try executeOutput(
            result: DoctorCommandFixtures.emptyResult(),
            rules: [],
            path: "/empty"
        )

        XCTAssertEqual(output.overallHealth, .healthy)
        XCTAssertEqual(output.healthScore.value, 85)
        XCTAssertEqual(output.storage.logicalBytes, 0)
        XCTAssertEqual(output.storage.recoverableBytes, 0)
        XCTAssertEqual(output.storage.fileCount, 0)
        XCTAssertEqual(output.storage.folderCount, 1)
        XCTAssertEqual(output.storage.analyzedNodes, 0)
        XCTAssertEqual(output.storage.unknownNodes, 1)
        XCTAssertEqual(output.risks.total, 0)
        XCTAssertEqual(output.recommendations.total, 0)
        XCTAssertEqual(
            output.warnings.map(\.code),
            [.unknownOwnership, .noMatchingRules]
        )
    }

    func testJSONOutputMatchesStableVersionOneSnapshot() throws {
        let scanner = DoctorCommandScannerStub(
            behavior: .success(DoctorCommandFixtures.developerResult())
        )
        let cli = makeDoctorCLI(
            scanner: scanner,
            rules: DoctorCommandFixtures.developerRules(),
            currentDirectory: URL(fileURLWithPath: "/developer", isDirectory: true)
        )

        let execution = try execute(
            cli,
            arguments: ["doctor", "/developer", "--json"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        let expectedJSON = [
            #"{"command":"doctor","confidence":{"high":1,"low":1,"lowPercent":50,"medium":0,"#,
            #""total":2},"durations":{"analysisSeconds":1.25,"scanSeconds":0.75},"healthScore":{"base":100,"#,
            #""penalties":{"criticalRisk":0,"diskFullness":0,"lowConfidence":10,"recoverableStorage":10,"#,
            #""reviewRequired":3,"unknownOwnership":10},"value":67},"overallHealth":"needs-attention","#,
            #""path":"/developer","recommendations":{"keep":0,"requiresReview":1,"safeToClean":1,"#,
            #""systemManaged":0,"total":2},"risks":{"critical":0,"review":1,"safe":1,"total":2},"#,
            #""schemaVersion":1,"storage":{"analyzedNodes":2,"fileCount":3,"folderCount":1,"#,
            #""logicalBytes":1000,"recoverableBytes":400,"recoverablePercent":40,"unknownNodes":2,"#,
            #""unknownPercent":50,"volumeCapacityBytes":1000,"volumeFreeBytes":250,"#,
            #""volumeUsedBytes":750,"volumeUsedPercent":75},"warnings":[{"code":"unknown-ownership","#,
            #""message":"2 nodes have unknown ownership."},{"code":"low-confidence","#,
            #""message":"1 classification has low confidence."},{"code":"large-recoverable-opportunity","#,
            #""message":"40.00% of scanned logical storage is recoverable."}]}"#,
        ].joined()
        XCTAssertEqual(execution.output, expectedJSON)
    }

    func testPrettyJSONUsesTheSharedOutputWriter() throws {
        let scanner = DoctorCommandScannerStub(
            behavior: .success(DoctorCommandFixtures.healthyResult())
        )
        let cli = makeDoctorCLI(
            scanner: scanner,
            rules: [DoctorCommandFixtures.systemRule(path: "/healthy")],
            currentDirectory: URL(fileURLWithPath: "/healthy", isDirectory: true)
        )

        let execution = try execute(
            cli,
            arguments: ["doctor", "--json", "--pretty"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("\n"))
        XCTAssertTrue(execution.output.contains(#""overallHealth" : "healthy""#))
        XCTAssertEqual(
            try JSONDecoder().decode(
                DoctorCommandOutput.self,
                from: Data(execution.output.utf8)
            ).healthScore.value,
            100
        )
    }

    func testTerminalOutputContainsConciseCompleteReport() throws {
        let execution = try executeDeveloper(arguments: ["doctor"])

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("Owly Doctor"))
        XCTAssertTrue(execution.output.contains("⚠ Needs Attention"))
        XCTAssertTrue(execution.output.contains("Overall"))
        XCTAssertTrue(execution.output.contains("Score"))
        XCTAssertTrue(execution.output.contains("67/100"))
        XCTAssertTrue(execution.output.contains("Total"))
        XCTAssertTrue(execution.output.contains("1000 B"))
        XCTAssertTrue(execution.output.contains("Recoverable"))
        XCTAssertTrue(execution.output.contains("400 B"))
        XCTAssertTrue(execution.output.contains("40.00%"))
        XCTAssertTrue(execution.output.contains("Files"))
        XCTAssertTrue(execution.output.contains("Folders"))
        XCTAssertTrue(execution.output.contains("Analyzed"))
        XCTAssertTrue(execution.output.contains("Unknown"))
        XCTAssertTrue(execution.output.contains("Critical"))
        XCTAssertTrue(execution.output.contains("Review"))
        XCTAssertTrue(execution.output.contains("Safe to clean"))
        XCTAssertFalse(execution.output.contains("/developer/archive.bin"))
    }

    func testQuietModeProducesOneLineHealthSummary() throws {
        let execution = try executeDeveloper(
            arguments: ["doctor", "--quiet", "--no-color"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertFalse(execution.output.contains("\n"))
        XCTAssertTrue(execution.output.contains("health=needs-attention"))
        XCTAssertTrue(execution.output.contains("score=67"))
        XCTAssertTrue(execution.output.contains("recoverable=400 B"))
        XCTAssertTrue(execution.output.contains("warnings=3"))
    }

    func testVerboseModeIncludesAuditDetails() throws {
        let execution = try executeDeveloper(
            arguments: ["doctor", "--verbose"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("Analysis duration"))
        XCTAssertTrue(execution.output.contains("1.25 s"))
        XCTAssertTrue(execution.output.contains("Scan duration"))
        XCTAssertTrue(execution.output.contains("750 ms"))
        XCTAssertTrue(execution.output.contains("Confidence"))
        XCTAssertTrue(execution.output.contains("high 1 · medium 0 · low 1"))
        XCTAssertTrue(execution.output.contains("Disk fullness"))
        XCTAssertTrue(execution.output.contains("75.00%"))
        XCTAssertTrue(execution.output.contains("Unexplained nodes"))
        XCTAssertTrue(execution.output.contains("Recommendations"))
        XCTAssertTrue(
            execution.output.contains(
                "Score calculation"
            )
        )
        XCTAssertTrue(execution.output.hasSuffix("= 67"))
    }
}

extension DoctorCommandTests {
    func testInvalidPathMapsToNoInputExitCode() throws {
        let scanner = DoctorCommandScannerStub(
            behavior: .failure(.itemNotFound(path: "/missing"))
        )
        let cli = makeDoctorCLI(
            scanner: scanner,
            currentDirectory: URL(fileURLWithPath: "/missing", isDirectory: true)
        )

        let execution = try execute(
            cli,
            arguments: ["doctor", "/missing"]
        )

        XCTAssertEqual(execution.exitCode, .noInput)
        XCTAssertTrue(execution.output.contains("Error: Path not found"))
        XCTAssertTrue(execution.output.contains("/missing"))
        XCTAssertTrue(execution.output.contains("Suggestions:"))
        XCTAssertFalse(execution.output.contains("ScannerError"))
    }

    func testPermissionDeniedMapsToNoPermissionExitCode() throws {
        let scanner = DoctorCommandScannerStub(
            behavior: .failure(.permissionDenied(path: "/protected"))
        )
        let cli = makeDoctorCLI(
            scanner: scanner,
            currentDirectory: URL(fileURLWithPath: "/protected", isDirectory: true)
        )

        let execution = try execute(
            cli,
            arguments: ["doctor", "/protected", "--json"]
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

    func testRepeatedDoctorExecutionIsDeterministic() throws {
        let scanner = DoctorCommandScannerStub(
            behavior: .success(DoctorCommandFixtures.developerResult())
        )
        let cli = makeDoctorCLI(
            scanner: scanner,
            rules: DoctorCommandFixtures.developerRules(),
            currentDirectory: URL(fileURLWithPath: "/developer", isDirectory: true),
            clock: DoctorTestClock(durations: [1.25, 1.25])
        )

        let first = try execute(cli, arguments: ["doctor", "--json"])
        let second = try execute(cli, arguments: ["doctor", "--json"])

        XCTAssertEqual(first, second)
    }

    func testCriticalRuleOverridesScoreThreshold() throws {
        let output = try executeOutput(
            result: DoctorCommandFixtures.criticalResult(),
            rules: [DoctorCommandFixtures.criticalRule()],
            path: "/critical"
        )

        XCTAssertEqual(output.overallHealth, .critical)
        XCTAssertEqual(output.healthScore.value, 80)
        XCTAssertEqual(output.healthScore.penalties.criticalRisk, 20)
        XCTAssertEqual(output.risks.critical, 1)
        XCTAssertEqual(output.recommendations.keep, 1)
        XCTAssertEqual(output.warnings.map(\.code), [.criticalRisk])
    }
}

private extension DoctorCommandTests {
    func execute(
        _ cli: OwlyCLI,
        arguments: [String]
    ) throws -> CLIExecution {
        try waitForCLIResult {
            await cli.run(arguments: arguments)
        }
    }

    func executeOutput(
        result: ScanResult,
        rules: [Rule],
        path: String
    ) throws -> DoctorCommandOutput {
        let scanner = DoctorCommandScannerStub(behavior: .success(result))
        let cli = makeDoctorCLI(
            scanner: scanner,
            rules: rules,
            currentDirectory: URL(fileURLWithPath: path, isDirectory: true)
        )
        let execution = try execute(cli, arguments: ["doctor", "--json"])

        XCTAssertEqual(execution.exitCode, .success)
        return try JSONDecoder().decode(
            DoctorCommandOutput.self,
            from: Data(execution.output.utf8)
        )
    }

    func executeDeveloper(arguments: [String]) throws -> CLIExecution {
        let scanner = DoctorCommandScannerStub(
            behavior: .success(DoctorCommandFixtures.developerResult())
        )
        let cli = makeDoctorCLI(
            scanner: scanner,
            rules: DoctorCommandFixtures.developerRules(),
            currentDirectory: URL(fileURLWithPath: "/developer", isDirectory: true)
        )
        return try execute(cli, arguments: arguments)
    }
}
