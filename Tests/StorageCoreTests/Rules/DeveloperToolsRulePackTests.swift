import XCTest

@testable import StorageCore

final class DeveloperToolsRulePackTests: XCTestCase {
    private let loader = RuleLoader()

    func testPackLoadsInDeterministicOrder() throws {
        let first = developerToolRules(in: try loader.loadBundledRegistry())
        let second = developerToolRules(in: try loader.loadBundledRegistry())

        XCTAssertEqual(first.count, 22)
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.map(\.id), Self.expectedRuleOrder)
    }

    func testEveryRuleHasCompleteVersionTwoMetadataAndExplanation() throws {
        let rules = developerToolRules(in: try loader.loadBundledRegistry())

        for rule in rules {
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
        }
    }

    func testSafetyMetadataMatchesDeveloperToolsPolicy() throws {
        let rules = developerToolRules(in: try loader.loadBundledRegistry())
        let rulesByID = Dictionary(
            uniqueKeysWithValues: rules.map { ($0.id, $0) }
        )

        assertRules(
            Self.safeRuleIDs,
            in: rulesByID,
            riskLevel: .safe,
            safeToDelete: true
        )
        assertRules(
            Self.reviewRuleIDs,
            in: rulesByID,
            riskLevel: .review,
            safeToDelete: false
        )
        assertRules(
            Self.protectedRuleIDs,
            in: rulesByID,
            riskLevel: .critical,
            safeToDelete: false
        )
    }

    func testRegistryIndexesEveryApplicationAndPatternWithoutReparsing() throws {
        let registry = try loader.loadBundledRegistry()

        for application in Self.registryApplications {
            let indexes = registry.indexes(forApplication: application)

            XCTAssertFalse(indexes.isEmpty, application)
            XCTAssertEqual(
                indexes,
                indexes.sorted(),
                application
            )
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

    func testPackHasNoDuplicateIdentifiersOrPatterns() throws {
        let registry = try loader.loadBundledRegistry()
        let identifiers = registry.rules.map(\.id)
        let patterns = registry.rules.flatMap(\.pathPatterns)

        XCTAssertEqual(Set(identifiers).count, identifiers.count)
        XCTAssertEqual(Set(patterns).count, patterns.count)
        XCTAssertTrue(loader.bundledRulesValidationReport().isValid)
    }

    func testVersionOneRuleRemainsCompatibleWithExpandedPack() throws {
        let bundled = try loader.loadBundledRegistry()
        let legacy = try loader.loadRule(
            from: RuleFixtures.jsonData(
                id: "legacy-developer-tool",
                overrides: ["pathPatterns": ["/legacy-developer-tool"]]
            )
        )
        let combined = try RuleRegistry(rules: bundled.rules + [legacy])

        XCTAssertEqual(combined.count, bundled.count + 1)
        XCTAssertEqual(
            combined.metadata(forIdentifier: legacy.id)?.version,
            RuleSchema.version1MetadataVersion
        )
    }

    private func developerToolRules(
        in registry: RuleRegistry
    ) -> [Rule] {
        registry.rules.filter {
            Self.expectedRuleIDs.contains($0.id)
        }
    }

    private func assertRules(
        _ identifiers: [String],
        in rulesByID: [String: Rule],
        riskLevel: RiskLevel,
        safeToDelete: Bool
    ) {
        for identifier in identifiers {
            XCTAssertEqual(rulesByID[identifier]?.riskLevel, riskLevel, identifier)
            XCTAssertEqual(
                rulesByID[identifier]?.safeToDelete,
                safeToDelete,
                identifier
            )
        }
    }
}

private extension DeveloperToolsRulePackTests {
    static let expectedRuleOrder = [
        "android-avd-artifacts",
        "android-sdk-artifacts",
        "android-user-configuration",
        "gradle-caches",
        "gradle-daemon-logs",
        "gradle-user-configuration",
        "cursor-cache",
        "cursor-extension-download-cache",
        "cursor-logs",
        "cursor-user-data",
        "eclipse-user-data",
        "jetbrains-configuration",
        "jetbrains-logs",
        "jetbrains-system-data",
        "vscode-cache",
        "vscode-extension-download-cache",
        "vscode-logs",
        "vscode-user-data",
        "windsurf-cache",
        "windsurf-extension-download-cache",
        "windsurf-logs",
        "windsurf-user-data",
    ]

    static let expectedRuleIDs = Set(expectedRuleOrder)

    static let registryApplications = [
        "Android Studio",
        "Cursor",
        "Eclipse",
        "Gradle",
        "JetBrains IDEs",
        "Visual Studio Code",
        "Windsurf",
    ]

    static let safeRuleIDs = [
        "cursor-cache",
        "cursor-logs",
        "gradle-caches",
        "gradle-daemon-logs",
        "jetbrains-logs",
        "vscode-cache",
        "vscode-logs",
        "windsurf-cache",
        "windsurf-logs",
    ]

    static let reviewRuleIDs = [
        "android-avd-artifacts",
        "android-sdk-artifacts",
        "cursor-extension-download-cache",
        "jetbrains-system-data",
        "vscode-extension-download-cache",
        "windsurf-extension-download-cache",
    ]

    static let protectedRuleIDs = [
        "android-user-configuration",
        "cursor-user-data",
        "eclipse-user-data",
        "gradle-user-configuration",
        "jetbrains-configuration",
        "vscode-user-data",
        "windsurf-user-data",
    ]
}
