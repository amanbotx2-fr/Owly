import Foundation
import XCTest

@testable import StorageCLI

// swiftlint:disable type_body_length
final class RulePackFoundationFixtureTests: XCTestCase {
    // swiftlint:disable:next function_body_length
    func testCollectionUsesProductionMergePrecedenceAndProvenance() throws {
        let workspace = try RuleFixtureWorkspace()
        let suite = try RulePackFixtureSuite(workspace: workspace)
        try suite.createPack(
            directory: "20-broad",
            identifier: "owly-rules-foundation-broad",
            rules: [
                FoundationPackRule(
                    id: "foundation-broad",
                    path: "/rule-pack-foundation/",
                    recommendation: "safe",
                    category: "cache"
                )
            ]
        )
        try suite.createPack(
            directory: "10-specific",
            identifier: "owly-rules-foundation-specific",
            rules: [
                FoundationPackRule(
                    id: "foundation-specific",
                    path: "/rule-pack-foundation/cache",
                    recommendation: "keep",
                    category: "application-data"
                )
            ]
        )
        try suite.writeFixtures([
            [
                "name": "exact pack rule wins",
                "path": "/rule-pack-foundation/cache",
                "expect": [
                    "matches": true,
                    "winningRule": "foundation-specific",
                    "patternKind": "exact",
                    "category": "application-data",
                    "recommendation": "keep",
                    "risk": "critical",
                    "confidence": 0.9,
                    "provenance": [
                        "source": "rule-pack",
                        "identifier": "owly-rules-foundation-specific",
                    ],
                    "explanation": [
                        "reason": "Synthetic fixture rule.",
                        "purpose": "Synthetic fixture purpose.",
                    ],
                ],
            ],
            [
                "name": "prefix pack rule matches descendant",
                "path": "/rule-pack-foundation/child",
                "expect": [
                    "matches": true,
                    "winningRule": "foundation-broad",
                    "provenance": [
                        "source": "rule-pack",
                        "identifier": "owly-rules-foundation-broad",
                    ],
                ],
            ],
            [
                "name": "bundled rule remains active",
                "path": "~/Library/Caches/Google/Chrome/Default/Cache",
                "expect": [
                    "matches": true,
                    "winningRule": "chrome-cache",
                    "provenance": ["source": "built-in"],
                ],
            ],
        ])

        let execution = try runJSON(workspace, target: suite.target)
        let output = try decode(execution)

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(output.success)
        XCTAssertEqual(output.ruleFiles, 2)
        XCTAssertEqual(output.loadedRules, 184)
        XCTAssertEqual(output.passed, 3)
        XCTAssertEqual(
            output.results.compactMap(\.winningRule),
            ["foundation-specific", "foundation-broad", "chrome-cache"]
        )
    }

    func testDuplicateRuleIdentifierProducesDeterministicFixtureDiagnostic() throws {
        let workspace = try RuleFixtureWorkspace()
        let suite = try RulePackFixtureSuite(workspace: workspace)
        try suite.createPack(
            directory: "10-first",
            identifier: "owly-rules-first",
            rules: [FoundationPackRule(id: "shared-rule", path: "/first")]
        )
        try suite.createPack(
            directory: "20-second",
            identifier: "owly-rules-second",
            rules: [FoundationPackRule(id: "shared-rule", path: "/second")]
        )
        try suite.writeFixtures([ruleFixtureNoMatch("validation gate", path: "/unmatched")])

        let output = try decode(runJSON(workspace, target: suite.target))

        XCTAssertFalse(output.success)
        XCTAssertEqual(output.skipped, 1)
        XCTAssertTrue(
            output.diagnostics.contains {
                $0.message.contains("[duplicate-identifier]")
            }
        )
    }

    func testDuplicatePathProducesDeterministicFixtureDiagnostic() throws {
        let workspace = try RuleFixtureWorkspace()
        let suite = try RulePackFixtureSuite(workspace: workspace)
        try suite.createPack(
            directory: "10-first",
            identifier: "owly-rules-first",
            rules: [FoundationPackRule(id: "first-rule", path: "/shared/cache")]
        )
        try suite.createPack(
            directory: "20-second",
            identifier: "owly-rules-second",
            rules: [FoundationPackRule(id: "second-rule", path: "/shared/cache")]
        )
        try suite.writeFixtures([ruleFixtureNoMatch("validation gate", path: "/unmatched")])

        let output = try decode(runJSON(workspace, target: suite.target))

        XCTAssertFalse(output.success)
        XCTAssertTrue(
            output.diagnostics.contains {
                $0.message.contains("[duplicate-pattern]")
            }
        )
    }

    func testDuplicateIdentityAfterIncompatiblePackIsReportedByFixtureHarness() throws {
        let workspace = try RuleFixtureWorkspace()
        let suite = try RulePackFixtureSuite(workspace: workspace)
        try suite.createPack(
            directory: "10-future",
            identifier: "owly-rules-shared",
            minimumOwlyVersion: "3.0.0",
            rules: [FoundationPackRule(id: "future-rule", path: "/future")]
        )
        try suite.createPack(
            directory: "20-current",
            identifier: "owly-rules-shared",
            rules: [FoundationPackRule(id: "current-rule", path: "/current")]
        )
        try suite.writeFixtures([ruleFixtureNoMatch("validation gate", path: "/unmatched")])

        let output = try decode(runJSON(workspace, target: suite.target))
        let messages = output.diagnostics.map(\.message)

        XCTAssertFalse(output.success)
        XCTAssertTrue(messages.contains { $0.contains("[incompatible-pack-version]") })
        XCTAssertTrue(messages.contains { $0.contains("[duplicate-pack-identifier]") })
    }

    func testInvalidManifestScenariosAreRejectedThroughFixtureHarness() throws {
        let scenarios = [
            InvalidManifestScenario(
                name: "unsupported-schema",
                diagnosticCode: "[unsupported-pack-schema-version]",
                mutation: { $0["schemaVersion"] = 99 }
            ),
            InvalidManifestScenario(
                name: "malformed-metadata",
                diagnosticCode: "[invalid-pack-manifest]",
                mutation: { $0["author"] = " " }
            ),
        ]

        for scenario in scenarios {
            let workspace = try RuleFixtureWorkspace()
            let suite = try RulePackFixtureSuite(workspace: workspace)
            let pack = try suite.createPack(
                directory: scenario.name,
                identifier: "owly-rules-\(scenario.name)",
                rules: [
                    FoundationPackRule(
                        id: "\(scenario.name)-rule",
                        path: "/\(scenario.name)"
                    )
                ],
                manifestMutation: scenario.mutation
            )
            try suite.writeFixtures(
                [ruleFixtureNoMatch("validation gate", path: "/unmatched")],
                at: pack
            )

            let output = try decode(runJSON(workspace, target: pack))

            XCTAssertFalse(output.success, scenario.name)
            XCTAssertTrue(
                output.diagnostics.contains {
                    $0.message.contains(scenario.diagnosticCode)
                },
                scenario.name
            )
        }
    }

    func testMalformedManifestIsRejectedThroughFixtureHarness() throws {
        let workspace = try RuleFixtureWorkspace()
        let suite = try RulePackFixtureSuite(workspace: workspace)
        let pack = try suite.createPack(
            directory: "malformed",
            identifier: "owly-rules-malformed"
        )
        try workspace.write("{not-json", to: pack.appendingPathComponent("manifest.json"))
        try suite.writeFixtures(
            [ruleFixtureNoMatch("validation gate", path: "/unmatched")],
            at: pack
        )

        let output = try decode(runJSON(workspace, target: pack))

        XCTAssertFalse(output.success)
        XCTAssertTrue(
            output.diagnostics.contains {
                $0.message.contains("[malformed-pack-manifest]")
            }
        )
    }

    func testJSONAndTerminalOutputAreStableAcrossRepeatedExecution() throws {
        let workspace = try RuleFixtureWorkspace()
        let suite = try RulePackFixtureSuite(workspace: workspace)
        try suite.createPack(
            directory: "stable",
            identifier: "owly-rules-stable",
            rules: [FoundationPackRule(id: "stable-rule", path: "/stable")]
        )
        try suite.writeFixtures([
            [
                "name": "stable pack",
                "path": "/stable",
                "expect": [
                    "matches": true,
                    "winningRule": "stable-rule",
                    "provenance": [
                        "source": "rule-pack",
                        "identifier": "owly-rules-stable",
                    ],
                ],
            ]
        ])

        let firstJSON = try runJSON(workspace, target: suite.target)
        let secondJSON = try runJSON(workspace, target: suite.target)
        let firstTerminal = try runTerminal(workspace, target: suite.target)
        let secondTerminal = try runTerminal(workspace, target: suite.target)

        XCTAssertEqual(firstJSON, secondJSON)
        XCTAssertEqual(firstTerminal, secondTerminal)
        XCTAssertEqual(firstJSON.exitCode, .success)
        XCTAssertEqual(firstTerminal.exitCode, .success)
        XCTAssertTrue(firstTerminal.output.contains("✓ stable pack"))
        XCTAssertTrue(firstTerminal.output.contains("Loaded rules   183"))
    }

    private func runJSON(
        _ workspace: RuleFixtureWorkspace,
        target: URL
    ) throws -> CLIExecution {
        try waitForCLIResult {
            await workspace.makeCLI().run(arguments: [
                "validate-rules", target.path, "--run-tests", "--json",
            ])
        }
    }

    private func runTerminal(
        _ workspace: RuleFixtureWorkspace,
        target: URL
    ) throws -> CLIExecution {
        try waitForCLIResult {
            await workspace.makeCLI(clock: FixtureClock(step: 0.25)).run(arguments: [
                "validate-rules", target.path, "--run-tests", "--no-color",
            ])
        }
    }

    private func decode(_ execution: CLIExecution) throws -> RuleFixtureCommandOutput {
        try JSONDecoder().decode(
            RuleFixtureCommandOutput.self,
            from: Data(execution.output.utf8)
        )
    }
}
// swiftlint:enable type_body_length
