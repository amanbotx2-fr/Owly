import Foundation
import XCTest

@testable import StorageCore

final class RuleCompatibilityTests: XCTestCase {
    private let loader = RuleLoader()

    func testSchemaVersionOneLoadsWithDeterministicMetadataDefaults() throws {
        let rule = try loader.loadRule(from: RuleFixtures.jsonData())

        XCTAssertEqual(rule.schemaVersion, .version1)
        XCTAssertEqual(rule.displayName, rule.application)
        XCTAssertEqual(rule.version, RuleSchema.version1MetadataVersion)
        XCTAssertEqual(rule.author, rule.owner)
        XCTAssertEqual(rule.supportedMacOSVersions, .all)
        XCTAssertEqual(rule.description, rule.explanation)
        XCTAssertEqual(rule.priority, RuleSchema.version1Priority)
    }

    func testSchemaVersionsOneAndTwoCanShareOneRegistry() throws {
        let directory = try RuleTestDirectory()
        let versionOneURL = try directory.write(
            RuleFixtures.jsonData(
                id: "legacy-rule",
                overrides: ["pathPatterns": ["/legacy"]]
            ),
            to: "legacy.json"
        )
        let versionTwoURL = try directory.write(
            RuleFixtures.jsonData(
                id: "metadata-rule",
                schemaVersion: 2,
                overrides: ["pathPatterns": ["/metadata"]]
            ),
            to: "metadata.json"
        )

        let registry = try loader.loadRegistry(
            at: [versionOneURL, versionTwoURL]
        )

        XCTAssertEqual(
            registry.rules.map(\.schemaVersion),
            [.version1, .version2]
        )
        XCTAssertEqual(
            registry.metadata.map(\.displayName),
            ["Xcode", "Xcode Derived Data"]
        )
        XCTAssertEqual(
            registry.compiledRules.map { $0.patterns[0].pattern.original },
            ["/legacy", "/metadata"]
        )
    }

    func testVersionTwoMissingMetadataReturnsTypedValidationError() throws {
        let data = try RuleFixtures.jsonData(
            schemaVersion: 2,
            removing: ["description"]
        )

        XCTAssertThrowsError(
            try loader.loadRule(from: data, source: "v2.json")
        ) { error in
            XCTAssertEqual(
                error as? RuleError,
                .missingRequiredField(
                    field: "description",
                    source: "xcode-derived-data"
                )
            )
        }
    }

    func testVersionOneResolutionBehaviorRemainsUnchanged() throws {
        let rule = try loader.loadRule(
            from: RuleFixtures.jsonData(
                id: "legacy-root",
                overrides: ["pathPatterns": ["/root/"]]
            )
        )
        let compiled = try RuleCompiler().compile(rule)
        let tree = Tree(root: TreeFixtures.sampleRoot())

        let first = RuleResolver().resolve(tree: tree, rules: [compiled])
        let second = RuleResolver().resolve(tree: tree, rules: [compiled])

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.count, tree.count - 1)
        XCTAssertEqual(first.first?.matchedPath, "/root/alpha")
        XCTAssertEqual(first.last?.matchedPath, "/root/zeta.log")
    }
}
