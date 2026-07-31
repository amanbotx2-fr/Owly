import Foundation
import XCTest

@testable import StorageCore

// swiftlint:disable type_body_length
final class CustomRuleLoaderTests: XCTestCase {
    func testLoadsMinimalYAMLRuleWithCompleteDefaults() throws {
        let directory = try RuleTestDirectory()
        try write(
            """
            id: mycompany_cache
            match:
              path: ~/Library/Application Support/MyCompany/Cache
            recommendation: safe
            confidence: 97
            reason: Company cache directory.
            """,
            named: "company.yaml",
            in: directory
        )

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )
        let rule = try XCTUnwrap(runtime.registry.rule(forIdentifier: "mycompany_cache"))

        XCTAssertEqual(rule.pathPatterns, ["~/Library/Application Support/MyCompany/Cache"])
        XCTAssertEqual(rule.riskLevel, .safe)
        XCTAssertTrue(rule.safeToDelete)
        XCTAssertEqual(rule.confidence, 0.97)
        XCTAssertEqual(rule.description, "Company cache directory.")
        XCTAssertEqual(rule.source, .custom)
        XCTAssertEqual(runtime.report.customRuleCount, 1)
        XCTAssertEqual(runtime.report.loadedFiles, ["company.yaml"])
        XCTAssertTrue(runtime.report.diagnostics.isEmpty)
    }

    func testLoadsJSONRule() throws {
        let directory = try RuleTestDirectory()
        try write(
            """
            {
              "id": "json_cache",
              "match": {"path": "~/Library/Caches/JSONTool"},
              "recommendation": "review",
              "application": "JSON Tool"
            }
            """,
            named: "rule.json",
            in: directory
        )

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )
        let rule = try XCTUnwrap(runtime.registry.rule(forIdentifier: "json_cache"))

        XCTAssertEqual(rule.application, "JSON Tool")
        XCTAssertEqual(rule.riskLevel, .review)
        XCTAssertFalse(rule.safeToDelete)
    }

    func testDiscoveryAndRegistryOrderingAreDeterministic() throws {
        let directory = try RuleTestDirectory()
        try write(addRule(id: "zeta", path: "/custom/zeta"), named: "20-zeta.yml", in: directory)
        try write(
            addRule(id: "alpha", path: "/custom/alpha"), named: "10-alpha.yaml", in: directory)
        try write("ignored", named: "00-ignore.txt", in: directory)

        let first = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )
        let second = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )

        XCTAssertEqual(first.registry.rules.map(\.id), ["built-in-cache", "alpha", "zeta"])
        XCTAssertEqual(first.registry.rules.map(\.id), second.registry.rules.map(\.id))
        XCTAssertEqual(first.report, second.report)
        XCTAssertEqual(first.report.loadedFiles, ["10-alpha.yaml", "20-zeta.yml"])
    }

    func testOverrideReplacesOnlyExplicitFields() throws {
        let directory = try RuleTestDirectory()
        try write(
            """
            extends: built-in-cache
            confidence: 95
            reason: Company policy permits removing this cache.
            """,
            named: "override.yaml",
            in: directory
        )
        let original = try XCTUnwrap(try builtInRegistry().rule(forIdentifier: "built-in-cache"))

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )
        let rule = try XCTUnwrap(runtime.registry.rule(forIdentifier: "built-in-cache"))

        XCTAssertEqual(rule.application, original.application)
        XCTAssertEqual(rule.pathPatterns, original.pathPatterns)
        XCTAssertEqual(rule.riskLevel, original.riskLevel)
        XCTAssertEqual(rule.confidence, 0.95)
        XCTAssertEqual(rule.explanation, "Company policy permits removing this cache.")
        XCTAssertEqual(rule.source, .customOverride)
        XCTAssertEqual(runtime.report.overrideCount, 1)
    }

    func testDisableRunsAfterOverrideAndRemovesRule() throws {
        let directory = try RuleTestDirectory()
        try write(
            "extends: built-in-cache\nconfidence: 95", named: "10-override.yaml", in: directory)
        try write("disable: built-in-cache", named: "20-disable.yml", in: directory)

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )

        XCTAssertNil(runtime.registry.rule(forIdentifier: "built-in-cache"))
        XCTAssertEqual(runtime.report.overrideCount, 1)
        XCTAssertEqual(runtime.report.disabledCount, 1)
        XCTAssertEqual(runtime.registry.count, 0)
    }

    func testCustomRuleCanReplacePatternOwnedByDisabledBuiltIn() throws {
        let directory = try RuleTestDirectory()
        try write(
            addRule(id: "replacement", path: "/built-in/cache"),
            named: "10-replacement.yaml",
            in: directory
        )
        try write("disable: built-in-cache", named: "20-disable.yaml", in: directory)

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )

        XCTAssertNil(runtime.registry.rule(forIdentifier: "built-in-cache"))
        XCTAssertNotNil(runtime.registry.rule(forIdentifier: "replacement"))
        XCTAssertTrue(runtime.report.diagnostics.isEmpty)
    }

    func testDuplicateIdentifiersAndOverridesAreRejected() throws {
        let directory = try RuleTestDirectory()
        try write(
            addRule(id: "duplicate", path: "/custom/one"), named: "10-one.yaml", in: directory)
        try write(
            addRule(id: "duplicate", path: "/custom/two"), named: "20-two.yaml", in: directory)
        try write("extends: built-in-cache\nconfidence: 91", named: "30-one.yml", in: directory)
        try write("extends: built-in-cache\nconfidence: 92", named: "40-two.yml", in: directory)

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )

        XCTAssertEqual(runtime.report.customRuleCount, 1)
        XCTAssertEqual(runtime.report.overrideCount, 1)
        XCTAssertEqual(
            runtime.report.diagnostics.map(\.code),
            [.duplicateIdentifier, .duplicateOverride]
        )
    }

    func testCircularInheritanceAndMissingParentsAreDiagnosed() throws {
        let directory = try RuleTestDirectory()
        try write("id: alpha\nextends: beta", named: "10-alpha.yaml", in: directory)
        try write("id: beta\nextends: alpha", named: "20-beta.yaml", in: directory)
        try write("id: orphan\nextends: absent", named: "30-orphan.yaml", in: directory)

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )

        XCTAssertNil(runtime.registry.rule(forIdentifier: "alpha"))
        XCTAssertNil(runtime.registry.rule(forIdentifier: "beta"))
        XCTAssertNil(runtime.registry.rule(forIdentifier: "orphan"))
        XCTAssertTrue(runtime.report.diagnostics.contains { $0.code == .circularInheritance })
        XCTAssertTrue(runtime.report.diagnostics.contains { $0.code == .missingParent })
    }

    func testInvalidFilesDoNotPreventValidRulesFromLoading() throws {
        let directory = try RuleTestDirectory()
        try write("not: [valid", named: "10-malformed.yaml", in: directory)
        try write(
            addRule(id: "valid", path: "/custom/valid"), named: "20-valid.yaml", in: directory)
        try write(
            addRule(id: "bad-confidence", path: "/custom/confidence")
                + "\nconfidence: 101",
            named: "30-confidence.yaml",
            in: directory
        )
        try write(
            addRule(id: "bad-pattern", path: "relative/path"),
            named: "40-pattern.yaml",
            in: directory
        )
        try write(
            addRule(id: "future", path: "/custom/future") + "\nschemaVersion: 99",
            named: "50-future.yaml",
            in: directory
        )

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )

        XCTAssertNotNil(runtime.registry.rule(forIdentifier: "valid"))
        XCTAssertEqual(runtime.report.customRuleCount, 1)
        XCTAssertEqual(runtime.report.loadedFiles, ["20-valid.yaml"])
        XCTAssertEqual(
            Set(runtime.report.diagnostics.map(\.code)),
            [.malformedDocument, .invalidConfidence, .malformedPattern, .unsupportedSchemaVersion]
        )
    }

    func testYAMLDiagnosticsIncludeLineWhenAvailable() throws {
        let directory = try RuleTestDirectory()
        try write(
            """
            id: invalid
            match:
              path: relative/path
            recommendation: safe
            """,
            named: "invalid.yaml",
            in: directory
        )

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )

        XCTAssertEqual(runtime.report.diagnostics.first?.code, .malformedPattern)
        XCTAssertEqual(runtime.report.diagnostics.first?.line, 3)
    }

    func testValidationRejectsInvalidEnumsAndMissingRequiredFields() throws {
        let directory = try RuleTestDirectory()
        try write(
            addRule(id: "bad-recommendation", path: "/custom/recommendation")
                .replacingOccurrences(of: "safe", with: "delete-everything"),
            named: "10-recommendation.yaml",
            in: directory
        )
        try write(
            addRule(id: "bad-category", path: "/custom/category")
                + "\ncategory: imaginary",
            named: "20-category.yaml",
            in: directory
        )
        try write("id: missing-match\nrecommendation: safe", named: "30-match.yaml", in: directory)
        try write(
            "id: missing-recommendation\nmatch:\n  path: /custom/missing", named: "40-rec.yaml",
            in: directory)

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )

        XCTAssertEqual(
            runtime.report.diagnostics.map(\.code),
            [
                .invalidRecommendation,
                .invalidCategory,
                .missingRequiredField,
                .missingRequiredField,
            ]
        )
        XCTAssertEqual(runtime.report.customRuleCount, 0)
    }

    func testMissingDirectoryIsBackwardCompatible() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("OwlyMissingRules-\(UUID().uuidString)")

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory
        )

        XCTAssertEqual(runtime.registry.rules, try builtInRegistry().rules)
        XCTAssertFalse(runtime.report.hasCustomActivity)
        XCTAssertTrue(runtime.report.diagnostics.isEmpty)
    }

    func testHundredsOfRulesCompileIntoOneIndexedRegistry() throws {
        let directory = try RuleTestDirectory()
        for index in 0..<300 {
            try write(
                addRule(id: "custom-\(index)", path: "/custom/\(index)"),
                named: String(format: "%03d.yaml", index),
                in: directory
            )
        }

        let runtime = CustomRuleLoader().load(
            builtInRegistry: try builtInRegistry(),
            from: directory.url
        )

        XCTAssertEqual(runtime.report.customRuleCount, 300)
        XCTAssertEqual(runtime.registry.count, 301)
        XCTAssertNotNil(runtime.registry.compiledRule(forIdentifier: "custom-299"))
    }
}
// swiftlint:enable type_body_length

private extension CustomRuleLoaderTests {
    func builtInRegistry() throws -> RuleRegistry {
        try RuleRegistry(
            rules: [
                Rule(
                    id: "built-in-cache",
                    schemaVersion: .version2,
                    application: "Built-in Tool",
                    owner: "Owly",
                    category: .cache,
                    purpose: "Stores reproducible cache data.",
                    explanation: "The application recreates this cache.",
                    riskLevel: .safe,
                    cleanupStrategy: "Remove the cache.",
                    confidence: 0.98,
                    safeToDelete: true,
                    pathPatterns: ["/built-in/cache"],
                    references: nil,
                    displayName: "Built-in Cache",
                    version: "1.0.0",
                    author: "Owly contributors",
                    supportedMacOSVersions: .all,
                    description: "A built-in cache rule.",
                    priority: 100
                )
            ]
        )
    }

    func addRule(id: String, path: String) -> String {
        """
        id: \(id)
        match:
          path: \(path)
        recommendation: safe
        """
    }

    func write(
        _ string: String,
        named filename: String,
        in directory: RuleTestDirectory
    ) throws {
        try directory.write(Data(string.utf8), to: filename)
    }
}
