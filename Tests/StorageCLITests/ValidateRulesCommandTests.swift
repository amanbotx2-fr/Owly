import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class ValidateRulesCommandTests: XCTestCase {
    func testDefaultDirectoryCanBeEmptyWithoutInitializingStorageEngine() throws {
        let fixture = try ValidationCLIFixture()
        let probe = ValidationEngineProbe()
        let cli = fixture.makeCLI(engineProbe: probe)

        let execution = try waitForCLIResult {
            await cli.run(arguments: ["validate-rules", "--no-color"])
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.hasPrefix("Owly Rule Validation"))
        XCTAssertTrue(execution.output.contains("No supported rule files found."))
        XCTAssertTrue(execution.output.contains("Validation successful."))
        XCTAssertEqual(probe.initializationCount, 0)
    }

    func testDirectoryValidationAndVerboseOutputExposeResolutionDetails() throws {
        let fixture = try ValidationCLIFixture()
        try fixture.write(
            "extends: chrome-cache\nconfidence: 95\nreason: Team policy.",
            to: "10-override.yaml"
        )
        try fixture.write(
            "id: custom-cache\nmatch:\n  path: /custom/cache\nrecommendation: safe",
            to: "20-custom.yml"
        )
        let cli = fixture.makeCLI()
        let rulesPath = fixture.rulesDirectory.path

        let execution = try waitForCLIResult {
            await cli.run(arguments: [
                "validate-rules", rulesPath, "--verbose", "--no-color",
            ])
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("✓ 10-override.yaml"))
        XCTAssertTrue(execution.output.contains("✓ 20-custom.yml"))
        XCTAssertTrue(execution.output.contains("Validation Details"))
        XCTAssertTrue(execution.output.contains("Resolved parent   chrome-cache"))
        XCTAssertTrue(execution.output.contains("Overridden fields confidence, reason"))
        XCTAssertTrue(execution.output.contains("Rules     2"))
    }

    func testSingleFileJSONOutputIsStableAndUsesValidationExitCode() throws {
        let fixture = try ValidationCLIFixture()
        try fixture.write("{broken", to: "broken.json")
        let file = fixture.rulesDirectory.appendingPathComponent("broken.json")
        let cli = fixture.makeCLI()

        let first = try waitForCLIResult {
            await cli.run(arguments: ["validate-rules", file.path, "--json"])
        }
        let second = try waitForCLIResult {
            await cli.run(arguments: ["validate-rules", file.path, "--json"])
        }
        let normalized = first.output.replacingOccurrences(
            of: fixture.root.path,
            with: "<ROOT>"
        )
        let expected = [
            #"{"command":"validate-rules","errors":[{"code":"malformed-document","#,
            #""file":"broken.json","message":"The file is not a valid custom-rule JSON document.","#,
            #""severity":"error"}],"fileResults":[{"file":"broken.json","inheritanceChain":[],"#,
            #""overriddenFields":[],"rules":0,"valid":false}],"files":1,"information":[],"#,
            #""rules":0,"schemaVersion":1,"success":false,"target":"<ROOT>/.config/owly/rules/broken.json","#,
            #""warnings":[]}"#,
        ].joined()

        XCTAssertEqual(first.exitCode, .validationFailed)
        XCTAssertEqual(first, second)
        XCTAssertEqual(normalized, expected)
    }

    func testSingleYAMLFileSucceedsWithPrettyJSON() throws {
        let fixture = try ValidationCLIFixture()
        try fixture.write(
            "id: custom-cache\nmatch:\n  path: /custom/cache\nrecommendation: safe",
            to: "custom.yaml"
        )
        let file = fixture.rulesDirectory.appendingPathComponent("custom.yaml")
        let cli = fixture.makeCLI()

        let execution = try waitForCLIResult {
            await cli.run(arguments: ["validate-rules", file.path, "--json", "--pretty"])
        }
        let output = try JSONDecoder().decode(
            RuleValidationCommandOutput.self,
            from: Data(execution.output.utf8)
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(output.success)
        XCTAssertEqual(output.files, 1)
        XCTAssertEqual(output.rules, 1)
        XCTAssertEqual(output.fileResults.first?.operation, .add)
        XCTAssertTrue(execution.output.contains("\n  \"command\""))
    }

    func testMissingExplicitTargetUsesFilesystemExitCode() throws {
        let fixture = try ValidationCLIFixture()
        let missing = fixture.root.appendingPathComponent("missing")
        let cli = fixture.makeCLI()

        let execution = try waitForCLIResult {
            await cli.run(arguments: ["validate-rules", missing.path, "--no-color"])
        }

        XCTAssertEqual(execution.exitCode, .noPermission)
        XCTAssertTrue(execution.output.contains("Error: Rule path not found"))
        XCTAssertTrue(execution.output.contains(missing.path))
        XCTAssertTrue(execution.output.contains("Exit code: 77"))
        XCTAssertFalse(execution.output.contains("StorageCLI."))
    }

    func testUnsupportedFileIsAValidationFailure() throws {
        let fixture = try ValidationCLIFixture()
        try fixture.write("not a rule", to: "rule.txt")
        let file = fixture.rulesDirectory.appendingPathComponent("rule.txt")
        let cli = fixture.makeCLI()

        let execution = try waitForCLIResult {
            await cli.run(arguments: ["validate-rules", file.path, "--no-color"])
        }

        XCTAssertEqual(execution.exitCode, .validationFailed)
        XCTAssertTrue(execution.output.contains("Only .json, .yaml, and .yml"))
        XCTAssertTrue(execution.output.contains("Validation failed."))
    }

    func testUnreadableFileUsesFilesystemExitCode() throws {
        let fixture = try ValidationCLIFixture()
        try fixture.write(
            "id: protected\nmatch:\n  path: /protected\nrecommendation: safe",
            to: "protected.yaml"
        )
        let file = fixture.rulesDirectory.appendingPathComponent("protected.yaml")
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file.path)
        defer {
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o600],
                ofItemAtPath: file.path
            )
        }
        let cli = fixture.makeCLI()

        let execution = try waitForCLIResult {
            await cli.run(arguments: ["validate-rules", file.path, "--no-color"])
        }

        XCTAssertEqual(execution.exitCode, .noPermission)
        XCTAssertTrue(execution.output.contains("Error: Rule path is not readable"))
        XCTAssertTrue(execution.output.contains("Exit code: 77"))
    }

    func testValidationExitCodesAreDedicatedAndStable() {
        XCTAssertEqual(CLIExitCode.generalFailure.rawValue, 1)
        XCTAssertEqual(CLIExitCode.validationFailed.rawValue, 2)
        XCTAssertEqual(CLIError.ruleValidationInternalFailure.exitCode, .generalFailure)
        XCTAssertEqual(
            CLIError.ruleValidationInput(.unreadable(path: "/rules")).exitCode,
            .noPermission
        )
    }
}

private final class ValidationCLIFixture {
    let root: URL
    let rulesDirectory: URL

    init() throws {
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OwlyValidateRulesCLI-\(UUID().uuidString)")
        rulesDirectory =
            root
            .appendingPathComponent(".config", isDirectory: true)
            .appendingPathComponent("owly", isDirectory: true)
            .appendingPathComponent("rules", isDirectory: true)
        try FileManager.default.createDirectory(
            at: rulesDirectory,
            withIntermediateDirectories: true
        )
    }

    deinit {
        try? FileManager.default.removeItem(at: root)
    }

    func write(_ value: String, to filename: String) throws {
        try Data(value.utf8).write(to: rulesDirectory.appendingPathComponent(filename))
    }

    func makeCLI(engineProbe: ValidationEngineProbe = ValidationEngineProbe()) -> OwlyCLI {
        OwlyCLI(
            context: CLIContext(
                configuration: CLIConfiguration(colorMode: .never),
                engineFactory: engineProbe.makeEngine,
                currentDirectory: root,
                homeDirectory: root
            )
        )
    }
}

private final class ValidationEngineProbe: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0

    var initializationCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return count
    }

    func makeEngine() -> StorageEngine {
        lock.lock()
        count += 1
        lock.unlock()
        return StorageEngine(
            configuration: StorageEngineConfiguration(ruleSource: .provided([]))
        )
    }
}
