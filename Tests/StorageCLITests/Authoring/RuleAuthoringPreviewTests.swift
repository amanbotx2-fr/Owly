import Foundation
import XCTest

@testable import StorageCLI

final class RuleAuthoringPreviewTests: XCTestCase {
    func testInvalidFixtureReferenceIsActionable() throws {
        let workspace = try RuleFixtureWorkspace()
        let pack = workspace.root.appendingPathComponent("fixture-reference")
        let cli = workspace.makeCLI()
        _ = try run(cli, ["author", "create-pack", pack.path])
        let fixture = pack.appendingPathComponent("fixtures/example.fixtures.json")
        let original = try String(contentsOf: fixture, encoding: .utf8)
        try workspace.write(
            original.replacingOccurrences(
                of: #""winningRule": "example-app-cache""#,
                with: #""winningRule": "missing-rule""#
            ),
            to: fixture
        )

        let execution = try run(
            cli,
            [
                "author", "validate-pack", pack.path, "--json",
            ])
        let output = try decode(execution)

        XCTAssertEqual(execution.exitCode, .validationFailed)
        let diagnostic = try XCTUnwrap(
            output.diagnostics.first { $0.code == "invalid-fixture-reference" }
        )
        XCTAssertEqual(diagnostic.ruleIdentifier, "missing-rule")
        XCTAssertTrue(diagnostic.suggestion.contains("merged production registry"))
    }

    // swiftlint:disable:next function_body_length
    func testPrecedenceConflictAndExplanationUseProductionPipeline() throws {
        let workspace = try RuleFixtureWorkspace()
        let pack = workspace.root.appendingPathComponent("precedence-pack")
        let cli = workspace.makeCLI()
        _ = try run(
            cli,
            [
                "author", "create-pack", pack.path,
                "--identifier", "owly-rules-precedence",
            ])
        let extraRule = RuleAuthoringTemplates().rule(
            identifier: "example-app-subcache",
            application: "Example Application"
        ).replacingOccurrences(
            of: "~/Library/Caches/com.example.ExampleApp/",
            with: "~/Library/Caches/com.example.ExampleApp/Subcache/"
        )
        try workspace.write(
            extraRule,
            to: pack.appendingPathComponent("rules/subcache.json")
        )
        let candidate = "~/Library/Caches/com.example.ExampleApp/Subcache/item"

        let validation = try decode(
            try run(
                cli,
                [
                    "author", "validate-pack", pack.path,
                    "--candidate", candidate,
                    "--json",
                ]))
        let explanation = try decode(
            try run(
                cli,
                [
                    "author", "explain-rule", pack.path, candidate, "--json",
                ]))

        XCTAssertTrue(validation.success)
        XCTAssertTrue(
            validation.diagnostics.contains {
                $0.code == "precedence-conflict" && $0.severity == .info
            })
        XCTAssertEqual(validation.previews.first?.matches.count, 2)
        XCTAssertEqual(
            validation.previews.first?.winningRule,
            "example-app-subcache"
        )
        XCTAssertEqual(explanation.action, "explain-rule")
        XCTAssertEqual(explanation.previews.first?.recommendation, "safe-to-clean")
        XCTAssertEqual(explanation.previews.first?.risk, "safe")
        XCTAssertEqual(explanation.previews.first?.confidence, 0.95)
        XCTAssertEqual(
            explanation.previews.first?.provenance,
            "rule-pack:owly-rules-precedence"
        )
        XCTAssertTrue(
            explanation.previews.first?.reason.contains("Reproducible cache") == true
        )
    }

    func testJSONAndTerminalValidationAreDeterministic() throws {
        let workspace = try RuleFixtureWorkspace()
        let pack = workspace.root.appendingPathComponent("stable-pack")
        let cli = workspace.makeCLI()
        _ = try run(cli, ["author", "create-pack", pack.path])

        let firstJSON = try run(
            cli,
            [
                "author", "validate-pack", pack.path, "--json",
            ])
        let secondJSON = try run(
            cli,
            [
                "author", "validate-pack", pack.path, "--json",
            ])
        let firstTerminal = try run(
            cli,
            [
                "author", "validate-pack", pack.path, "--no-color",
            ])
        let secondTerminal = try run(
            cli,
            [
                "author", "validate-pack", pack.path, "--no-color",
            ])

        XCTAssertEqual(firstJSON, secondJSON)
        XCTAssertEqual(firstTerminal, secondTerminal)
        XCTAssertTrue(firstTerminal.output.contains("✓ Validation successful"))
        XCTAssertTrue(firstTerminal.output.contains("Passed         2"))
        let normalized = firstTerminal.output.replacingOccurrences(
            of: workspace.root.path,
            with: "<workspace>"
        )
        XCTAssertEqual(stableChecksum(normalized), 5_465_020_096_086_009_827)
    }

    func testTemplateFileWritesNeverOverwriteExistingContent() throws {
        let workspace = try RuleFixtureWorkspace()
        let file = workspace.root.appendingPathComponent("rule.json")
        let cli = workspace.makeCLI()
        let first = try run(
            cli,
            [
                "author", "rule-template", "--file", file.path,
            ])
        let original = try String(contentsOf: file, encoding: .utf8)
        let second = try run(
            cli,
            [
                "author", "rule-template", "--file", file.path,
            ])

        XCTAssertEqual(first.exitCode, .success)
        XCTAssertEqual(second.exitCode, .usage)
        XCTAssertTrue(second.output.contains("destination already exists"))
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), original)
    }

    func testAuthorNamespaceDoesNotChangeFrozenRootHelp() throws {
        let workspace = try RuleFixtureWorkspace()
        let cli = workspace.makeCLI()
        let root = try run(cli, ["--help"])
        let author = try run(cli, ["author", "--help"])

        XCTAssertFalse(root.output.contains("  author"))
        XCTAssertTrue(author.output.contains("USAGE: owly author"))
        XCTAssertTrue(author.output.contains("create-pack"))
        XCTAssertTrue(author.output.contains("validate-pack"))
        XCTAssertTrue(author.output.contains("explain-rule"))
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

    private func stableChecksum(_ value: String) -> UInt64 {
        value.utf8.reduce(UInt64(14_695_981_039_346_656_037)) {
            ($0 ^ UInt64($1)) &* 1_099_511_628_211
        }
    }
}
