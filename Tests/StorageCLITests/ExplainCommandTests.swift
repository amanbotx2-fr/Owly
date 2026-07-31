import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class ExplainCommandTests: XCTestCase {
    func testKnownApplicationUsesStorageEngineIntelligence() throws {
        let output = try executeOutput(
            result: ExplainCommandFixtures.applicationResult(),
            rules: [ExplainCommandFixtures.applicationRule()],
            path: ExplainCommandFixtures.applicationPath
        )

        XCTAssertEqual(output.status, .classified)
        XCTAssertEqual(output.classification?.application, "Xcode")
        XCTAssertEqual(output.classification?.category, .buildArtifact)
        XCTAssertEqual(output.classification?.ownership, "Apple")
        XCTAssertEqual(output.classification?.deletionSafety, .safeToDelete)
        XCTAssertEqual(output.explanation.summary, "Xcode generated this derived build data.")
        XCTAssertEqual(output.confidence, ExplainConfidenceOutput(value: 0.95, level: .high))
        XCTAssertEqual(output.risk, .safe)
        XCTAssertEqual(output.recommendations.map(\.kind), [.safeToClean])
        XCTAssertEqual(output.recoverableStorage.bytes, 4_096)
        XCTAssertEqual(output.matchedRule?.identifier, "xcode-derived-data")
        XCTAssertNil(output.matchedRule?.matchType)
    }

    func testUnknownDirectoryExplainsMissingRuleWithoutLeakingChildClassification() throws {
        let output = try executeOutput(
            result: ExplainCommandFixtures.unknownResult(),
            rules: [ExplainCommandFixtures.knownChildRule()],
            path: ExplainCommandFixtures.unknownPath
        )

        XCTAssertEqual(output.status, .unknown)
        XCTAssertNil(output.classification)
        XCTAssertEqual(
            output.unknownReason,
            "No matching rule was found for the requested path."
        )
        XCTAssertEqual(output.explanation.source, .classificationStatus)
        XCTAssertNil(output.confidence)
        XCTAssertNil(output.risk)
        XCTAssertEqual(output.recommendations, [])
        XCTAssertEqual(output.recoverableStorage.availability, .unavailable)
        XCTAssertNil(output.recoverableStorage.bytes)
        XCTAssertNil(output.matchedRule)
        XCTAssertFalse(output.explanation.summary.contains("child"))
    }

    func testSystemDirectoryProducesSystemManagedRecommendation() throws {
        let output = try executeOutput(
            result: ExplainCommandFixtures.systemResult(),
            rules: [ExplainCommandFixtures.systemRule()],
            path: ExplainCommandFixtures.systemPath
        )

        XCTAssertEqual(output.classification?.application, "macOS")
        XCTAssertEqual(output.classification?.category, .system)
        XCTAssertEqual(output.classification?.deletionSafety, .notDeclaredSafe)
        XCTAssertEqual(output.risk, .critical)
        XCTAssertEqual(output.recommendations.map(\.kind), [.systemManaged])
        XCTAssertEqual(output.recoverableStorage.bytes, 0)
    }

    func testUserDirectoryProducesKeepRecommendation() throws {
        let output = try executeOutput(
            result: ExplainCommandFixtures.userResult(),
            rules: [ExplainCommandFixtures.userRule()],
            path: ExplainCommandFixtures.userPath
        )

        XCTAssertEqual(output.classification?.application, "User Documents")
        XCTAssertEqual(output.classification?.category, .userData)
        XCTAssertEqual(output.classification?.ownership, "Current User")
        XCTAssertEqual(output.classification?.deletionSafety, .notDeclaredSafe)
        XCTAssertEqual(output.confidence?.level, .medium)
        XCTAssertEqual(output.risk, .critical)
        XCTAssertEqual(output.recommendations.map(\.kind), [.keep])
    }

    func testJSONOutputMatchesStableVersionOneSnapshot() throws {
        let execution = try executeKnown(arguments: [
            "explain",
            ExplainCommandFixtures.applicationPath,
            "--json",
        ])

        XCTAssertEqual(execution.exitCode, .success)
        let expectedJSON = [
            #"{"classification":{"application":"Xcode","category":"build-artifact","#,
            #""deletionSafety":"safe-to-delete","ownership":"Apple"},"command":"explain","#,
            #""confidence":{"level":"high","value":0.95},"explanation":{"cleanupStrategy":"Remove it "#,
            #"when Xcode is not building.","purpose":"Stores reproducible Xcode build products.","#,
            #""source":"rule-metadata","summary":"Xcode generated this derived build data."},"#,
            #""matchedRule":{"identifier":"xcode-derived-data","source":"declarative-rule"},"#,
            #""path":"/Users/test/Library/Developer/Xcode/DerivedData","recommendations":[{"kind":"#,
            #""safe-to-clean","title":"Safe to clean"}],"recoverableStorage":{"availability":"#,
            #""available","bytes":4096},"risk":"safe","schemaVersion":1,"status":"classified"}"#,
        ].joined()
        XCTAssertEqual(execution.output, expectedJSON)
    }

    func testTerminalOutputIsCompleteRuleBackedAndPathSpecific() throws {
        let execution = try executeKnown(arguments: [
            "explain",
            ExplainCommandFixtures.applicationPath,
            "--no-color",
        ])

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.hasPrefix("Owly Explain\n✓ Safe to Clean"))
        XCTAssertTrue(execution.output.contains("Application"))
        XCTAssertTrue(execution.output.contains("Xcode"))
        XCTAssertTrue(execution.output.contains("Category"))
        XCTAssertTrue(execution.output.contains("Build Artifact"))
        XCTAssertTrue(execution.output.contains("Ownership"))
        XCTAssertTrue(execution.output.contains("Apple"))
        XCTAssertTrue(execution.output.contains("Deletion safety"))
        XCTAssertTrue(execution.output.contains("Safe to delete"))
        XCTAssertTrue(execution.output.contains("Recommendation"))
        XCTAssertTrue(execution.output.contains("Safe to Clean"))
        XCTAssertTrue(execution.output.contains("Confidence"))
        XCTAssertTrue(execution.output.contains("95%"))
        XCTAssertTrue(execution.output.contains("Risk"))
        XCTAssertTrue(execution.output.contains("Low"))
        XCTAssertTrue(execution.output.contains("Estimated recovery"))
        XCTAssertTrue(execution.output.contains("4.0 KiB"))
        XCTAssertTrue(execution.output.contains("Matched rule"))
        XCTAssertTrue(execution.output.contains("xcode-derived-data"))
        XCTAssertTrue(execution.output.contains("Reason"))
        XCTAssertTrue(execution.output.contains("Why"))
        XCTAssertFalse(execution.output.contains("Rule Metadata"))
    }

    func testVerboseOutputIncludesRuleBackedDiagnostics() throws {
        let execution = try executeKnown(arguments: [
            "explain",
            ExplainCommandFixtures.applicationPath,
            "--verbose",
        ])

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(
            execution.output.contains("Stores reproducible Xcode build products.")
        )
        XCTAssertTrue(execution.output.contains("Confidence"))
        XCTAssertTrue(execution.output.contains("95%"))
        XCTAssertTrue(execution.output.contains("Risk"))
        XCTAssertTrue(execution.output.contains("Low"))
        XCTAssertTrue(execution.output.contains("Estimated recovery"))
        XCTAssertTrue(execution.output.contains("4.0 KiB"))
        XCTAssertTrue(execution.output.contains("Matched rule"))
        XCTAssertTrue(execution.output.contains("xcode-derived-data"))
        XCTAssertTrue(execution.output.contains("Rule Metadata"))
        XCTAssertTrue(execution.output.contains("Version"))
        XCTAssertTrue(execution.output.contains("1.0.0"))
        XCTAssertTrue(execution.output.contains("Author"))
        XCTAssertTrue(execution.output.contains("Apple"))
        XCTAssertTrue(execution.output.contains("Explanation source"))
        XCTAssertTrue(execution.output.contains("Rule metadata"))
    }

    func testRelativePathResolvesThroughStorageEngineExactlyOnce() throws {
        let scanner = ExplainCommandScannerStub(
            behavior: .success(ExplainCommandFixtures.applicationResult())
        )
        let cli = makeExplainCLI(
            scanner: scanner,
            rules: [ExplainCommandFixtures.applicationRule()],
            currentDirectory: URL(
                fileURLWithPath: "/Users/test/Library/Developer/Xcode",
                isDirectory: true
            )
        )

        let execution = try execute(
            cli,
            arguments: ["explain", "DerivedData", "--json"]
        )
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(receivedURLs.map(\.path), [ExplainCommandFixtures.applicationPath])
    }

    func testInvalidPathMapsToNoInputExitCode() throws {
        let scanner = ExplainCommandScannerStub(
            behavior: .failure(.itemNotFound(path: "/missing"))
        )
        let cli = makeExplainCLI(
            scanner: scanner,
            currentDirectory: URL(fileURLWithPath: "/", isDirectory: true)
        )

        let execution = try execute(cli, arguments: ["explain", "/missing"])

        XCTAssertEqual(execution.exitCode, .noInput)
        XCTAssertTrue(execution.output.contains("Error: Path not found"))
        XCTAssertTrue(execution.output.contains("/missing"))
        XCTAssertTrue(execution.output.contains("Suggestions:"))
        XCTAssertFalse(execution.output.contains("ScannerError"))
    }

    func testPermissionDeniedMapsToNoPermissionExitCode() throws {
        let scanner = ExplainCommandScannerStub(
            behavior: .failure(.permissionDenied(path: "/protected"))
        )
        let cli = makeExplainCLI(
            scanner: scanner,
            currentDirectory: URL(fileURLWithPath: "/", isDirectory: true)
        )

        let execution = try execute(
            cli,
            arguments: ["explain", "/protected", "--json"]
        )

        XCTAssertEqual(execution.exitCode, .noPermission)
        XCTAssertEqual(
            execution.output,
            #"{"fields":{"exitCode":"77"},"message":"Permission was denied while reading: "#
                + #"/protected","status":"failure"}"#
        )
        XCTAssertFalse(execution.output.contains("StorageCore."))
    }

    func testMissingPathReturnsUsageExitWithoutCallingEngine() throws {
        let scanner = ExplainCommandScannerStub(
            behavior: .success(ExplainCommandFixtures.applicationResult())
        )
        let cli = makeExplainCLI(
            scanner: scanner,
            currentDirectory: URL(fileURLWithPath: "/", isDirectory: true)
        )

        let execution = try execute(cli, arguments: ["explain"])
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(execution.exitCode, .usage)
        XCTAssertTrue(execution.output.contains("Missing expected argument '<path>'"))
        XCTAssertEqual(receivedURLs, [])
    }

    func testRepeatedJSONExecutionIsDeterministic() throws {
        let scanner = ExplainCommandScannerStub(
            behavior: .success(ExplainCommandFixtures.applicationResult())
        )
        let cli = makeExplainCLI(
            scanner: scanner,
            rules: [ExplainCommandFixtures.applicationRule()],
            currentDirectory: URL(
                fileURLWithPath: ExplainCommandFixtures.applicationPath,
                isDirectory: true
            )
        )

        let first = try execute(cli, arguments: ["explain", ".", "--json"])
        let second = try execute(cli, arguments: ["explain", ".", "--json"])

        XCTAssertEqual(first, second)
    }
}

private extension ExplainCommandTests {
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
    ) throws -> ExplainCommandOutput {
        let scanner = ExplainCommandScannerStub(behavior: .success(result))
        let cli = makeExplainCLI(
            scanner: scanner,
            rules: rules,
            currentDirectory: URL(fileURLWithPath: path, isDirectory: true)
        )
        let execution = try execute(cli, arguments: ["explain", path, "--json"])

        XCTAssertEqual(execution.exitCode, .success)
        return try JSONDecoder().decode(
            ExplainCommandOutput.self,
            from: Data(execution.output.utf8)
        )
    }

    func executeKnown(arguments: [String]) throws -> CLIExecution {
        let scanner = ExplainCommandScannerStub(
            behavior: .success(ExplainCommandFixtures.applicationResult())
        )
        let cli = makeExplainCLI(
            scanner: scanner,
            rules: [ExplainCommandFixtures.applicationRule()],
            currentDirectory: URL(
                fileURLWithPath: ExplainCommandFixtures.applicationPath,
                isDirectory: true
            )
        )
        return try execute(cli, arguments: arguments)
    }
}
