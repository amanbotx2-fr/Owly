import Foundation
import XCTest

@testable import StorageCLI

final class RuleFixtureHarnessCompatibilityTests: XCTestCase {
    func testTerminalOutputMatchesStableSnapshotIncludingElapsedTime() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeRule(id: "fixture-cache", path: "/fixture-harness/cache")
        try workspace.writeFixtures([
            [
                "name": "cache match",
                "path": "/fixture-harness/cache",
                "expect": ["matches": true, "winningRule": "fixture-cache"],
            ]
        ])
        let execution = try waitForCLIResult {
            await workspace.makeCLI(clock: FixtureClock(step: 0.25)).run(arguments: [
                "validate-rules", workspace.rulesDirectory.path,
                "--run-tests", "--no-color",
            ])
        }
        let normalized = execution.output.replacingOccurrences(
            of: workspace.root.path,
            with: "<ROOT>"
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(normalized, terminalSnapshot())
    }

    func testExplicitSkipIsReportedWithoutExecution() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeRule(id: "fixture-cache", path: "/fixture-harness/cache")
        try workspace.writeFixtures([
            [
                "name": "documented skip",
                "path": "/fixture-harness/cache",
                "skip": "Pending upstream path confirmation.",
                "expect": ["matches": true, "winningRule": "fixture-cache"],
            ]
        ])

        let output = try decode(runJSON(workspace))

        XCTAssertTrue(output.success)
        XCTAssertEqual(output.skipped, 1)
        XCTAssertEqual(output.results.first?.skipReason, "Pending upstream path confirmation.")
    }

    func testNormalValidationIgnoresFixturesAndRemainsByteIdentical() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeRule(id: "fixture-cache", path: "/fixture-harness/cache")
        let cli = workspace.makeCLI()
        let before = try waitForCLIResult {
            await cli.run(arguments: [
                "validate-rules", workspace.rulesDirectory.path, "--json",
            ])
        }
        try workspace.writeFixtures([
            ruleFixtureNoMatch("ignored without flag", path: "/fixture-harness/other")
        ])
        let after = try waitForCLIResult {
            await cli.run(arguments: [
                "validate-rules", workspace.rulesDirectory.path, "--json",
            ])
        }

        XCTAssertEqual(before, after)
        XCTAssertNoThrow(
            try JSONDecoder().decode(
                RuleValidationCommandOutput.self,
                from: Data(after.output.utf8)
            )
        )
    }

    func testSingleRuleFileRunsOnlyItsCorrespondingFixtureFile() throws {
        let workspace = try RuleFixtureWorkspace()
        let firstRule = try workspace.writeRule(
            id: "first-rule",
            path: "/fixture-harness/first",
            filename: "first.json"
        )
        try workspace.writeRule(
            id: "second-rule",
            path: "/fixture-harness/second",
            filename: "second.json"
        )
        try workspace.writeFixtures(
            [
                [
                    "path": "/fixture-harness/first",
                    "expect": ["matches": true, "winningRule": "first-rule"],
                ]
            ], filename: "first.fixtures.json")
        try workspace.writeFixtures(
            [
                [
                    "path": "/fixture-harness/second",
                    "expect": ["matches": true, "winningRule": "second-rule"],
                ]
            ], filename: "second.fixtures.json")

        let execution = try waitForCLIResult {
            await workspace.makeCLI().run(arguments: [
                "validate-rules", firstRule.path, "--run-tests", "--json",
            ])
        }
        let output = try decode(execution)

        XCTAssertTrue(output.success)
        XCTAssertEqual(output.ruleFiles, 1)
        XCTAssertEqual(output.fixtures, 1)
        XCTAssertEqual(output.fixtureFiles, ["fixtures/first.fixtures.json"])
    }

    func testRulePackFixtureUsesProductionPackProvenance() throws {
        let workspace = try RuleFixtureWorkspace()
        let pack = try workspace.makeRulePack()
        try workspace.writeFixtures(
            [
                [
                    "path": "/fixture-harness/pack-cache",
                    "expect": [
                        "matches": true,
                        "winningRule": "fixture-pack-cache",
                        "provenance": [
                            "source": "rule-pack",
                            "identifier": "owly-rules-fixture-test",
                        ],
                    ],
                ]
            ], filename: "pack.fixtures.json", directory: pack.appendingPathComponent("fixtures"))

        let execution = try waitForCLIResult {
            await workspace.makeCLI().run(arguments: [
                "validate-rules", pack.path, "--run-tests", "--json",
            ])
        }
        let output = try decode(execution)

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(output.success)
        XCTAssertEqual(output.loadedRules, 183)
    }

    func testEmptyCustomCollectionCompilesCompleteBundledRegistry() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeFixtures([
            [
                "path": "~/Library/Caches/Google/Chrome/Default/Cache",
                "expect": [
                    "matches": true,
                    "winningRule": "chrome-cache",
                    "provenance": ["source": "built-in"],
                ],
            ]
        ])

        let output = try decode(runJSON(workspace))

        XCTAssertTrue(output.success)
        XCTAssertEqual(output.loadedRules, 182)
        XCTAssertEqual(output.passed, 1)
    }

    func testInvalidRuleCollectionSkipsOtherwiseValidFixtures() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.write(
            "{broken", to: workspace.rulesDirectory.appendingPathComponent("bad.json"))
        try workspace.writeFixtures([
            ruleFixtureNoMatch("cannot run", path: "/fixture-harness/other")
        ])

        let execution = try runJSON(workspace)
        let output = try decode(execution)

        XCTAssertEqual(execution.exitCode, .validationFailed)
        XCTAssertFalse(output.success)
        XCTAssertEqual(output.skipped, 1)
        XCTAssertEqual(output.diagnostics.map(\.code), ["rule-validation-failed"])
    }

    private func runJSON(_ workspace: RuleFixtureWorkspace) throws -> CLIExecution {
        try waitForCLIResult {
            await workspace.makeCLI().run(arguments: [
                "validate-rules", workspace.rulesDirectory.path,
                "--run-tests", "--json",
            ])
        }
    }

    private func decode(_ execution: CLIExecution) throws -> RuleFixtureCommandOutput {
        try JSONDecoder().decode(
            RuleFixtureCommandOutput.self,
            from: Data(execution.output.utf8)
        )
    }

    private func terminalSnapshot() -> String {
        """
        Owly Rule Fixture Validation

        Target
          <ROOT>/rules

        Rules
          Rule files     1
          Loaded rules   183
          Fixture files  1

        Fixtures
        ✓ cache match
          /fixture-harness/cache
          Winning rule  fixture-cache

        Summary
          Fixtures  1
          Passed    1
          Failed    0
          Skipped   0
          Elapsed   250 ms
          Result    Fixture validation successful.
        """
    }
}
