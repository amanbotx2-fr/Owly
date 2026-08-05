import XCTest

@testable import StorageCore

final class DeveloperEcosystemExpansionRulePackTests: XCTestCase {
    private let loader = RuleLoader()

    func testExpandedRulesLoadInDeterministicOrder() throws {
        let first = expandedRules(in: try loader.loadBundledRegistry())
        let second = expandedRules(in: try loader.loadBundledRegistry())

        XCTAssertEqual(first.count, Self.expectedRuleOrder.count)
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.map(\.id), Self.expectedRuleOrder)
    }

    func testExpandedRulesHaveCompleteVersionTwoMetadata() throws {
        for rule in expandedRules(in: try loader.loadBundledRegistry()) {
            XCTAssertEqual(rule.schemaVersion, .version2, rule.id)
            XCTAssertFalse(rule.displayName.isEmpty, rule.id)
            XCTAssertFalse(rule.application.isEmpty, rule.id)
            XCTAssertEqual(rule.version, "1.0.0", rule.id)
            XCTAssertEqual(rule.author, "Owly contributors", rule.id)
            XCTAssertFalse(rule.owner.isEmpty, rule.id)
            XCTAssertFalse(rule.description.isEmpty, rule.id)
            XCTAssertFalse(rule.purpose.isEmpty, rule.id)
            XCTAssertFalse(rule.explanation.isEmpty, rule.id)
            XCTAssertFalse(rule.cleanupStrategy?.isEmpty ?? true, rule.id)
            XCTAssertEqual(rule.supportedMacOSVersions.minimum, "13.0", rule.id)
            XCTAssertNil(rule.supportedMacOSVersions.maximum, rule.id)
            XCTAssertGreaterThanOrEqual(rule.confidence, 0.9, rule.id)
            XCTAssertLessThan(rule.confidence, 1, rule.id)
            XCTAssertFalse(rule.references?.isEmpty ?? true, rule.id)
            XCTAssertEqual(rule.source, .builtIn, rule.id)
            XCTAssertNil(rule.sourceIdentifier, rule.id)
        }
    }

    func testExpandedRuleSafetyMetadataMatchesPolicy() throws {
        let rulesByID = Dictionary(
            uniqueKeysWithValues: expandedRules(
                in: try loader.loadBundledRegistry()
            ).map { ($0.id, $0) }
        )

        assertRules(
            Self.safeRuleIDs,
            in: rulesByID,
            riskLevel: .safe,
            safeToDelete: true,
            priority: 400
        )
        assertRules(
            Self.reviewRuleIDs,
            in: rulesByID,
            riskLevel: .review,
            safeToDelete: false,
            priority: 300
        )
        assertRules(
            Self.protectedRuleIDs,
            in: rulesByID,
            riskLevel: .critical,
            safeToDelete: false,
            priority: 100
        )
    }

    func testRegistryIndexesEveryExpandedRuleApplicationAndPattern() throws {
        let registry = try loader.loadBundledRegistry()

        for application in Self.applications {
            let indexes = registry.indexes(forApplication: application)

            XCTAssertFalse(indexes.isEmpty, application)
            XCTAssertEqual(indexes, indexes.sorted(), application)
            XCTAssertTrue(
                registry.rules(at: indexes).allSatisfy {
                    $0.application == application
                },
                application
            )
        }

        for identifier in Self.expectedRuleOrder {
            let rule = try XCTUnwrap(
                registry.rule(forIdentifier: identifier),
                identifier
            )
            let compiled = try XCTUnwrap(
                registry.compiledRule(forIdentifier: identifier),
                identifier
            )

            XCTAssertEqual(
                compiled.patterns.map(\.pattern.original),
                rule.pathPatterns,
                identifier
            )
            for pattern in rule.pathPatterns {
                XCTAssertEqual(
                    registry.rules(
                        at: registry.indexes(forPathPattern: pattern)
                    ).map(\.id),
                    [identifier],
                    pattern
                )
            }
        }
    }

    func testBundledRegistryHasExpectedExpandedStatisticsAndNoDuplicates() throws {
        let registry = try loader.loadBundledRegistry()
        let identifiers = registry.rules.map(\.id)
        let patterns = registry.rules.flatMap(\.pathPatterns)

        XCTAssertEqual(registry.count, 182)
        XCTAssertEqual(patterns.count, 384)
        XCTAssertEqual(Set(identifiers).count, identifiers.count)
        XCTAssertEqual(Set(patterns).count, patterns.count)
        XCTAssertTrue(loader.bundledRulesValidationReport().isValid)
    }

    func testVersionOneRuleRemainsCompatibleWithExpandedRegistry() throws {
        let bundled = try loader.loadBundledRegistry()
        let legacy = try loader.loadRule(
            from: RuleFixtures.jsonData(
                id: "legacy-developer-ecosystem",
                overrides: ["pathPatterns": ["/legacy-developer-ecosystem"]]
            )
        )
        let combined = try RuleRegistry(rules: bundled.rules + [legacy])

        XCTAssertEqual(combined.count, bundled.count + 1)
        XCTAssertEqual(legacy.schemaVersion, .version1)
        XCTAssertEqual(
            combined.metadata(forIdentifier: legacy.id)?.version,
            RuleSchema.version1MetadataVersion
        )
    }

    private func expandedRules(in registry: RuleRegistry) -> [Rule] {
        registry.rules.filter { Self.expectedRuleIDs.contains($0.id) }
    }

    private func assertRules(
        _ identifiers: [String],
        in rulesByID: [String: Rule],
        riskLevel: RiskLevel,
        safeToDelete: Bool,
        priority: Int
    ) {
        for identifier in identifiers {
            XCTAssertEqual(rulesByID[identifier]?.riskLevel, riskLevel, identifier)
            XCTAssertEqual(rulesByID[identifier]?.safeToDelete, safeToDelete, identifier)
            XCTAssertEqual(rulesByID[identifier]?.priority, priority, identifier)
        }
    }
}

private extension DeveloperEcosystemExpansionRulePackTests {
    static let expectedRuleOrder = [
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
        "bundler-cache",
        "bundler-user-data",
        "ruby-installed-toolchains",
        "rubygems-user-data",
        "unity-asset-store-downloads",
        "unity-editor-logs",
        "unity-package-manager-cache",
        "unity-user-data",
        "unreal-derived-data-cache",
        "unreal-user-data",
    ]

    static let expectedRuleIDs = Set(expectedRuleOrder)

    static let applications = [
        "Bundler",
        "Carthage",
        "CocoaPods",
        "Dart",
        "Flutter and Dart",
        "Go",
        "Godot",
        "Ruby",
        "RubyGems",
        "Unity",
        "Unreal Engine",
    ]

    static let safeRuleIDs = [
        "bundler-cache",
        "carthage-shared-cache",
        "cocoapods-cache",
        "dart-pub-package-cache",
        "go-build-cache",
        "go-module-cache",
        "godot-editor-cache",
        "unity-editor-logs",
        "unity-package-manager-cache",
        "unreal-derived-data-cache",
    ]

    static let reviewRuleIDs = [
        "cocoapods-repositories",
        "dart-pub-shared-data",
        "unity-asset-store-downloads",
    ]

    static let protectedRuleIDs = [
        "bundler-user-data",
        "cocoapods-user-data",
        "flutter-dart-user-configuration",
        "go-tool-installations-and-workspaces",
        "go-user-configuration",
        "godot-user-data",
        "ruby-installed-toolchains",
        "rubygems-user-data",
        "unity-user-data",
        "unreal-user-data",
    ]
}
