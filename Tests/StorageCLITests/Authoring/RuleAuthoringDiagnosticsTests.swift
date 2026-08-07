import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class RuleAuthoringDiagnosticsTests: XCTestCase {
    func testUnsupportedManifestSchemaUsesProductionDiagnostic() throws {
        let workspace = try RuleFixtureWorkspace()
        let cli = workspace.makeCLI()
        let pack = workspace.root.appendingPathComponent("unsupported-schema")
        _ = try run(cli, ["author", "create-pack", pack.path])
        let manifest = pack.appendingPathComponent("manifest.json")
        let original = try String(contentsOf: manifest, encoding: .utf8)
        try workspace.write(
            original.replacingOccurrences(
                of: #""schemaVersion": 1"#,
                with: #""schemaVersion": 99"#
            ),
            to: manifest
        )

        let output = try decode(
            try run(cli, ["author", "validate-pack", pack.path, "--json"])
        )

        XCTAssertFalse(output.success)
        XCTAssertTrue(
            output.diagnostics.contains {
                $0.code == CustomRuleDiagnosticCode.unsupportedPackSchemaVersion.rawValue
            })
    }

    func testVerboseValidationIncludesRulesAndCompiledSourcePatterns() throws {
        let workspace = try RuleFixtureWorkspace()
        let cli = workspace.makeCLI()
        let pack = workspace.root.appendingPathComponent("verbose-pack")
        _ = try run(cli, ["author", "create-pack", pack.path])

        let execution = try run(
            cli,
            [
                "author", "validate-pack", pack.path, "--verbose", "--no-color",
            ])

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("Loaded Rules"))
        XCTAssertTrue(execution.output.contains("example-app-cache"))
        XCTAssertTrue(
            execution.output.contains("~/Library/Caches/com.example.ExampleApp/")
        )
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
