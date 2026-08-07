import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class RuleAuthoringToolkitTests: XCTestCase {
    func testRuleAndManifestTemplatesAreCompleteAndDeterministic() throws {
        let templates = RuleAuthoringTemplates()
        let firstRule = templates.rule(
            identifier: "example-cache",
            application: "Example"
        )
        let secondRule = templates.rule(
            identifier: "example-cache",
            application: "Example"
        )
        let manifestText = templates.manifest(
            identifier: "owly-rules-example",
            name: "Example"
        )
        let manifest = try JSONDecoder().decode(
            PackManifest.self,
            from: Data(manifestText.utf8)
        )

        XCTAssertEqual(firstRule, secondRule)
        XCTAssertTrue(firstRule.contains(#""schemaVersion": 2"#))
        XCTAssertTrue(firstRule.contains(#""recommendation": "safe""#))
        XCTAssertTrue(firstRule.contains(#""supportedMacOSVersions""#))
        XCTAssertEqual(manifest.schemaVersion, 1)
        XCTAssertEqual(manifest.id, "owly-rules-example")
        XCTAssertEqual(manifest.minimumOwlyVersion, OwlyCore.version)
        XCTAssertTrue(
            PackValidator().validate(
                manifest,
                file: "manifest.json",
                currentOwlyVersion: OwlyCore.version
            ).isEmpty
        )
    }

    func testCreatePackProducesImmediatelyValidArtifactsAndFixtures() throws {
        let workspace = try RuleFixtureWorkspace()
        let pack = workspace.root.appendingPathComponent("generated-pack")
        let cli = workspace.makeCLI()

        let created = try run(
            cli,
            [
                "author", "create-pack", pack.path,
                "--identifier", "owly-rules-generated",
                "--name", "Generated Pack",
                "--no-color",
            ])
        let validated = try run(
            cli,
            [
                "author", "validate-pack", pack.path, "--json",
            ])
        let output = try decode(validated)

        XCTAssertEqual(created.exitCode, .success)
        XCTAssertEqual(validated.exitCode, .success)
        XCTAssertEqual(output.schemaVersion, 1)
        XCTAssertEqual(output.command, "rule-authoring")
        XCTAssertTrue(output.success)
        XCTAssertEqual(output.summary?.rules, 1)
        XCTAssertEqual(output.summary?.patterns, 1)
        XCTAssertEqual(output.summary?.fixtureCases, 2)
        XCTAssertEqual(output.summary?.passed, 2)
        XCTAssertEqual(output.summary?.errors, 0)
        XCTAssertEqual(output.rules.first?.source, RuleSource.rulePack.rawValue)
        XCTAssertEqual(
            output.rules.first?.sourceIdentifier,
            "owly-rules-generated"
        )
        XCTAssertTrue(
            FileManager.default.fileExists(
                atPath: pack.appendingPathComponent("README.md").path
            ))
        XCTAssertTrue(
            FileManager.default.fileExists(
                atPath: pack.appendingPathComponent("fixtures/example.fixtures.json").path
            ))
    }

    func testCreatePackDryRunDoesNotWriteAndOutputIsStable() throws {
        let workspace = try RuleFixtureWorkspace()
        let pack = workspace.root.appendingPathComponent("dry-run-pack")
        let cli = workspace.makeCLI()
        let arguments = [
            "author", "create-pack", pack.path, "--dry-run", "--json",
        ]

        let first = try run(cli, arguments)
        let second = try run(cli, arguments)
        let output = try decode(first)

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.exitCode, .success)
        XCTAssertTrue(output.dryRun)
        XCTAssertEqual(output.artifacts.count, 4)
        XCTAssertTrue(output.artifacts.allSatisfy { !$0.written })
        XCTAssertFalse(FileManager.default.fileExists(atPath: pack.path))
    }

    func testValidatePackReportsMalformedManifestAndEmptyPack() throws {
        let workspace = try RuleFixtureWorkspace()
        let malformed = workspace.root.appendingPathComponent("malformed-pack")
        try FileManager.default.createDirectory(at: malformed, withIntermediateDirectories: true)
        try workspace.write("{not-json", to: malformed.appendingPathComponent("manifest.json"))

        let malformedExecution = try run(
            workspace.makeCLI(),
            [
                "author", "validate-pack", malformed.path, "--json",
            ])
        let malformedOutput = try decode(malformedExecution)

        XCTAssertEqual(malformedExecution.exitCode, .validationFailed)
        XCTAssertTrue(
            malformedOutput.diagnostics.contains {
                $0.code == CustomRuleDiagnosticCode.malformedPackManifest.rawValue
            })

        let empty = workspace.root.appendingPathComponent("empty-pack")
        try FileManager.default.createDirectory(
            at: empty.appendingPathComponent("rules"),
            withIntermediateDirectories: true
        )
        try workspace.write(
            RuleAuthoringTemplates().manifest(
                identifier: "owly-rules-empty",
                name: "Empty"
            ),
            to: empty.appendingPathComponent("manifest.json")
        )
        let emptyOutput = try decode(
            try run(
                workspace.makeCLI(),
                [
                    "author", "validate-pack", empty.path, "--json",
                ]))

        XCTAssertFalse(emptyOutput.success)
        XCTAssertTrue(emptyOutput.diagnostics.contains { $0.code == "empty-pack" })
        XCTAssertTrue(emptyOutput.diagnostics.contains { $0.code == "missing-fixtures" })
    }

    // swiftlint:disable:next function_body_length
    func testPackValidationReportsMissingManifestDuplicateIdentifiersAndPaths() throws {
        let workspace = try RuleFixtureWorkspace()
        let cli = workspace.makeCLI()
        let missing = workspace.root.appendingPathComponent("missing-manifest")
        try FileManager.default.createDirectory(
            at: missing.appendingPathComponent("rules"),
            withIntermediateDirectories: true
        )
        let missingOutput = try decode(
            try run(
                cli,
                [
                    "author", "validate-pack", missing.path, "--json",
                ]))
        XCTAssertTrue(missingOutput.diagnostics.contains { $0.code == "missing-manifest" })

        let duplicateID = workspace.root.appendingPathComponent("duplicate-id")
        _ = try run(cli, ["author", "create-pack", duplicateID.path])
        let duplicateIdentifierRule = RuleAuthoringTemplates().rule(
            identifier: "example-app-cache",
            application: "Example Application"
        ).replacingOccurrences(
            of: "~/Library/Caches/com.example.ExampleApp/",
            with: "~/Library/Caches/com.example.OtherApp/"
        )
        try workspace.write(
            duplicateIdentifierRule,
            to: duplicateID.appendingPathComponent("rules/duplicate-id.json")
        )
        let duplicateIDOutput = try decode(
            try run(
                cli,
                [
                    "author", "validate-pack", duplicateID.path, "--json",
                ]))
        XCTAssertTrue(
            duplicateIDOutput.diagnostics.contains {
                $0.code == CustomRuleDiagnosticCode.duplicateIdentifier.rawValue
            })

        let duplicatePath = workspace.root.appendingPathComponent("duplicate-path")
        _ = try run(cli, ["author", "create-pack", duplicatePath.path])
        let duplicatePathRule = RuleAuthoringTemplates().rule(
            identifier: "different-rule",
            application: "Example Application"
        )
        try workspace.write(
            duplicatePathRule,
            to: duplicatePath.appendingPathComponent("rules/duplicate-path.json")
        )
        let duplicatePathOutput = try decode(
            try run(
                cli,
                [
                    "author", "validate-pack", duplicatePath.path, "--json",
                ]))
        XCTAssertTrue(
            duplicatePathOutput.diagnostics.contains {
                $0.code == CustomRuleDiagnosticCode.duplicatePattern.rawValue
            })
    }

    func testManifestCompatibilityAndUnknownMetadataDiagnosticsRemainProductionOwned() throws {
        let workspace = try RuleFixtureWorkspace()
        let cli = workspace.makeCLI()
        let pack = workspace.root.appendingPathComponent("manifest-diagnostics")
        _ = try run(cli, ["author", "create-pack", pack.path])
        let manifestFile = pack.appendingPathComponent("manifest.json")
        let original = try String(contentsOf: manifestFile, encoding: .utf8)
        try workspace.write(
            original
                .replacingOccurrences(
                    of: #""minimumOwlyVersion": "2.0.0""#,
                    with: #""minimumOwlyVersion": "99.0.0""#
                )
                .replacingOccurrences(
                    of: "\n}",
                    with: ",\n  \"futureMetadata\": true\n}"
                ),
            to: manifestFile
        )

        let output = try decode(
            try run(
                cli,
                [
                    "author", "validate-pack", pack.path, "--dry-run", "--json",
                ]))

        XCTAssertTrue(output.dryRun)
        XCTAssertTrue(
            output.diagnostics.contains {
                $0.code == CustomRuleDiagnosticCode.incompatiblePackVersion.rawValue
            })
        XCTAssertTrue(
            output.diagnostics.contains {
                $0.code == CustomRuleDiagnosticCode.unsupportedManifestField.rawValue
                    && $0.severity == .warning
            })
    }

    private func run(_ cli: OwlyCLI, _ arguments: [String]) throws -> CLIExecution {
        try waitForCLIResult {
            await cli.run(arguments: arguments)
        }
    }

    private func decode(_ execution: CLIExecution) throws -> RuleAuthoringCommandOutput {
        try JSONDecoder().decode(
            RuleAuthoringCommandOutput.self,
            from: Data(execution.output.utf8)
        )
    }

}
