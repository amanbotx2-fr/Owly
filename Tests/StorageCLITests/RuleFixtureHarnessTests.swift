import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class RuleFixtureHarnessTests: XCTestCase {
    func testPositiveNegativeAndProductionIntelligenceExpectationsPass() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeRule(
            id: "fixture-cache",
            path: "/fixture-harness/cache",
            recommendation: "safe",
            category: "cache",
            confidence: 0.95,
            purpose: "Provides deterministic test cache data.",
            explanation: "The fixture cache is recreated by its synthetic owner.",
            cleanupStrategy: "Remove the fixture cache; its synthetic owner recreates it.",
            description: "Synthetic cache storage for fixture harness tests."
        )
        try workspace.writeFixtures(productionExpectationFixtures())

        let execution = try runJSON(workspace)
        let output = try decode(execution)

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(output.success)
        XCTAssertEqual(output.loadedRules, 183)
        XCTAssertEqual(output.fixtures, 2)
        XCTAssertEqual(output.passed, 2)
        XCTAssertEqual(output.failed, 0)
        XCTAssertEqual(output.skipped, 0)
        XCTAssertEqual(output.results.map(\.status), ["passed", "passed"])
    }

    func testProductionPrecedenceSelectsMostSpecificThenExactPattern() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeRule(
            id: "fixture-broad",
            path: "/fixture-harness/",
            recommendation: "review"
        )
        try workspace.writeRule(
            id: "fixture-specific-prefix",
            path: "/fixture-harness/cache/",
            recommendation: "review"
        )
        try workspace.writeRule(
            id: "fixture-exact",
            path: "/fixture-harness/cache/item",
            recommendation: "keep"
        )
        try workspace.writeFixtures(
            [
                [
                    "name": "most specific prefix",
                    "path": "/fixture-harness/cache/child",
                    "expect": [
                        "matches": true,
                        "winningRule": "fixture-specific-prefix",
                        "patternKind": "directory-prefix",
                    ],
                ],
                [
                    "name": "exact beats prefixes",
                    "path": "/fixture-harness/cache/item",
                    "expect": [
                        "matches": true,
                        "winningRule": "fixture-exact",
                        "patternKind": "exact",
                    ],
                ],
            ],
            filename: "precedence.fixtures.json"
        )

        let output = try decode(runJSON(workspace))

        XCTAssertTrue(output.success)
        XCTAssertEqual(
            output.results.map(\.winningRule),
            ["fixture-specific-prefix", "fixture-exact"]
        )
    }

    func testMalformedFixtureDocumentIsAValidationFailure() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeRule(id: "fixture-cache", path: "/fixture-harness/cache")
        try workspace.writeRawFixture("{broken", filename: "broken.fixtures.json")

        let execution = try runJSON(workspace)
        let output = try decode(execution)

        XCTAssertEqual(execution.exitCode, .validationFailed)
        XCTAssertFalse(output.success)
        XCTAssertEqual(output.diagnostics.map(\.code), ["malformed-fixture-document"])
    }

    func testUnknownFixtureSchemaVersionIsRejected() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeRule(id: "fixture-cache", path: "/fixture-harness/cache")
        try workspace.writeRawFixture(
            #"{"schemaVersion":99,"fixtures":"future-shape"}"#,
            filename: "future.fixtures.json"
        )

        let execution = try runJSON(workspace)
        let output = try decode(execution)

        XCTAssertEqual(execution.exitCode, .validationFailed)
        XCTAssertEqual(output.diagnostics.map(\.code), ["unsupported-schema-version"])
    }

    func testInvalidNoMatchExpectationFailsWithoutRunningIt() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeRule(id: "fixture-cache", path: "/fixture-harness/cache")
        try workspace.writeFixtures(
            [
                [
                    "path": "/fixture-harness/cache",
                    "expect": [
                        "matches": false,
                        "winningRule": "fixture-cache",
                    ],
                ]
            ]
        )

        let output = try decode(runJSON(workspace))

        XCTAssertFalse(output.success)
        XCTAssertEqual(output.failed, 1)
        XCTAssertEqual(output.results.first?.diagnostics.map(\.code), ["invalid-expectation"])
    }

    func testFixtureFilesSortByNameAndCasesPreserveDeclarationOrder() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeRule(id: "fixture-cache", path: "/fixture-harness/cache")
        try workspace.writeFixtures(
            [
                namedNoMatch("second-in-first-file", path: "/fixture-harness/two"),
                namedNoMatch("third-in-first-file", path: "/fixture-harness/three"),
            ],
            filename: "10-first.fixtures.json"
        )
        try workspace.writeFixtures(
            [namedNoMatch("last-file", path: "/fixture-harness/four")],
            filename: "20-second.fixtures.json"
        )

        let first = try runJSON(workspace)
        let second = try runJSON(workspace)
        let output = try decode(first)

        XCTAssertEqual(first, second)
        XCTAssertEqual(
            output.results.compactMap(\.name),
            ["second-in-first-file", "third-in-first-file", "last-file"]
        )
        XCTAssertEqual(
            output.fixtureFiles,
            ["fixtures/10-first.fixtures.json", "fixtures/20-second.fixtures.json"]
        )
    }

    func testJSONOutputMatchesStableSnapshot() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeRule(id: "fixture-cache", path: "/fixture-harness/cache")
        try workspace.writeFixtures(
            [
                [
                    "name": "cache match",
                    "path": "/fixture-harness/cache",
                    "expect": [
                        "matches": true,
                        "winningRule": "fixture-cache",
                    ],
                ]
            ]
        )

        let execution = try runJSON(workspace)
        let normalized = execution.output.replacingOccurrences(
            of: workspace.root.path,
            with: "<ROOT>"
        )
        let expected = jsonSnapshot()

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(normalized, expected)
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

    private func productionExpectationFixtures() -> [[String: Any]] {
        [
            [
                "name": "positive metadata fixture",
                "path": "/fixture-harness/cache",
                "metadata": [
                    "kind": "folder", "logicalSizeBytes": 4096,
                    "fileCount": 3, "folderCount": 1,
                ],
                "expect": [
                    "matches": true, "winningRule": "fixture-cache",
                    "patternKind": "exact", "category": "cache",
                    "recommendation": "safe-to-clean", "risk": "safe",
                    "confidence": 0.95, "provenance": ["source": "custom"],
                    "explanation": [
                        "reason": "Synthetic cache storage for fixture harness tests.",
                        "rationale":
                            "Remove the fixture cache; its synthetic owner recreates it.",
                        "purpose": "Provides deterministic test cache data.",
                    ],
                ],
            ],
            namedNoMatch("negative boundary fixture", path: "/fixture-harness/cache-other"),
        ]
    }

    private func jsonSnapshot() -> String {
        [
            "{\"command\":\"validate-rules-tests\",\"diagnostics\":[],\"failed\":0,",
            "\"fixtureFiles\":[\"fixtures/rules.fixtures.json\"],\"fixtures\":1,",
            "\"loadedRules\":183,\"passed\":1,\"results\":[{\"diagnostics\":[],",
            "\"file\":\"fixtures/rules.fixtures.json\",\"index\":0,\"name\":\"cache match\",",
            "\"path\":\"/fixture-harness/cache\",\"status\":\"passed\",",
            "\"winningRule\":\"fixture-cache\"}],",
            "\"ruleFiles\":1,\"schemaVersion\":1,\"skipped\":0,\"success\":true,",
            "\"target\":\"<ROOT>/rules\"}",
        ].joined()
    }

    private func namedNoMatch(_ name: String, path: String) -> [String: Any] {
        [
            "name": name,
            "path": path,
            "expect": ["matches": false],
        ]
    }
}
