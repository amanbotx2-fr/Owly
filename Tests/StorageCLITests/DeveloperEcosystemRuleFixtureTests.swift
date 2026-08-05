import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class DeveloperEcosystemRuleFixtureTests: XCTestCase {
    func testCheckedInDeveloperEcosystemFixturesPassProductionPipeline() throws {
        let execution = try runFixtureSuite(json: true)
        let output = try JSONDecoder().decode(
            RuleFixtureCommandOutput.self,
            from: Data(execution.output.utf8)
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(output.success)
        XCTAssertEqual(output.ruleFiles, 0)
        XCTAssertEqual(output.loadedRules, 182)
        XCTAssertEqual(output.fixtures, 58)
        XCTAssertEqual(output.passed, 58)
        XCTAssertEqual(output.failed, 0)
        XCTAssertEqual(output.skipped, 0)
        XCTAssertEqual(
            Set(output.results.compactMap(\.winningRule)),
            Self.expandedRuleIDs
        )
    }

    func testCheckedInFixtureJSONIsByteDeterministicAcrossRuns() throws {
        let first = try runFixtureSuite(json: true)
        let second = try runFixtureSuite(json: true)

        XCTAssertEqual(first.exitCode, .success)
        XCTAssertEqual(first, second)
    }

    func testCheckedInFixtureTerminalOutputIsDeterministic() throws {
        let first = try runFixtureSuite(json: false)
        let second = try runFixtureSuite(json: false)

        XCTAssertEqual(first.exitCode, .success)
        XCTAssertEqual(first, second)
        XCTAssertTrue(first.output.contains("Fixtures  58"))
        XCTAssertTrue(first.output.contains("Passed    58"))
        XCTAssertTrue(first.output.contains("Failed    0"))
        XCTAssertTrue(first.output.contains("Fixture validation successful."))
    }

    private func runFixtureSuite(json: Bool) throws -> CLIExecution {
        let root = repositoryRoot()
        let target = root.appendingPathComponent(
            "Tests/Fixtures/RuleFixtures/developer-ecosystems",
            isDirectory: true
        )
        var arguments = [
            "validate-rules", target.path, "--run-tests",
        ]
        if json {
            arguments.append("--json")
        }
        let commandArguments = arguments
        let cli = makeCLI(root: root)

        return try waitForCLIResult {
            await cli.run(arguments: commandArguments)
        }
    }

    private func makeCLI(root: URL) -> OwlyCLI {
        OwlyCLI(
            context: CLIContext(
                configuration: CLIConfiguration(colorMode: .never),
                engine: StorageEngine(
                    configuration: StorageEngineConfiguration(ruleSource: .provided([]))
                ),
                currentDirectory: root,
                homeDirectory: root,
                currentDate: { Date(timeIntervalSince1970: 0) }
            )
        )
    }

    private func repositoryRoot() -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }
}

private extension DeveloperEcosystemRuleFixtureTests {
    static let expandedRuleIDs: Set<String> = [
        "bundler-cache",
        "bundler-user-data",
        "carthage-shared-cache",
        "cocoapods-cache",
        "cocoapods-repositories",
        "cocoapods-user-data",
        "dart-pub-package-cache",
        "dart-pub-shared-data",
        "flutter-dart-user-configuration",
        "go-build-cache",
        "go-module-cache",
        "go-tool-installations-and-workspaces",
        "go-user-configuration",
        "godot-editor-cache",
        "godot-user-data",
        "ruby-installed-toolchains",
        "rubygems-user-data",
        "unity-asset-store-downloads",
        "unity-editor-logs",
        "unity-package-manager-cache",
        "unity-user-data",
        "unreal-derived-data-cache",
        "unreal-user-data",
    ]
}
