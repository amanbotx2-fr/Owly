import XCTest

@testable import StorageCore

final class PackageManagersRulePackTests: XCTestCase {
    private let loader = RuleLoader()

    func testPackLoadsInDeterministicOrder() throws {
        let first = packageManagerRules(in: try loader.loadBundledRegistry())
        let second = packageManagerRules(in: try loader.loadBundledRegistry())

        XCTAssertEqual(first.count, 32)
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.map(\.id), Self.expectedRuleOrder)
    }

    func testEveryRuleHasCompleteVersionTwoMetadataAndExplanation() throws {
        let rules = packageManagerRules(in: try loader.loadBundledRegistry())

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

    func testSafetyMetadataMatchesPackageManagerPolicy() throws {
        let rules = packageManagerRules(in: try loader.loadBundledRegistry())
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

    func testRegistryIndexesEveryPackageManagerAndPattern() throws {
        let registry = try loader.loadBundledRegistry()

        for application in Self.registryApplications {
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
                id: "legacy-package-manager",
                overrides: ["pathPatterns": ["/legacy-package-manager"]]
            )
        )
        let combined = try RuleRegistry(rules: bundled.rules + [legacy])

        XCTAssertEqual(combined.count, bundled.count + 1)
        XCTAssertEqual(
            combined.metadata(forIdentifier: legacy.id)?.version,
            RuleSchema.version1MetadataVersion
        )
    }

    private func packageManagerRules(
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

private extension PackageManagersRulePackTests {
    static let expectedRuleOrder = [
        "gradle-caches",
        "gradle-daemon-logs",
        "gradle-user-configuration",
        "bun-install-cache",
        "bun-user-data",
        "cargo-registry-cache",
        "cargo-registry-index",
        "cargo-user-data",
        "conda-package-caches",
        "conda-user-data",
        "homebrew-build-logs",
        "homebrew-download-cache",
        "homebrew-installed-packages",
        "homebrew-user-configuration",
        "maven-local-repository",
        "maven-user-configuration",
        "npm-cache",
        "npm-global-installations",
        "npm-user-configuration",
        "pip-cache",
        "pip-user-configuration",
        "pnpm-cache",
        "pnpm-content-addressable-store",
        "pnpm-global-installations",
        "pnpm-user-configuration",
        "poetry-cache",
        "poetry-user-data",
        "poetry-virtual-environments",
        "uv-cache",
        "uv-managed-data",
        "yarn-global-cache",
        "yarn-user-data",
    ]

    static let expectedRuleIDs = Set(expectedRuleOrder)

    static let registryApplications = [
        "Bun",
        "Cargo",
        "Conda",
        "Gradle",
        "Homebrew",
        "Maven",
        "Poetry",
        "Yarn",
        "npm",
        "pip",
        "pnpm",
        "uv",
    ]

    static let safeRuleIDs = [
        "bun-install-cache",
        "cargo-registry-cache",
        "gradle-caches",
        "gradle-daemon-logs",
        "homebrew-build-logs",
        "homebrew-download-cache",
        "npm-cache",
        "pip-cache",
        "pnpm-cache",
        "pnpm-content-addressable-store",
        "poetry-cache",
        "uv-cache",
        "yarn-global-cache",
    ]

    static let reviewRuleIDs = [
        "cargo-registry-index",
        "conda-package-caches",
        "maven-local-repository",
    ]

    static let protectedRuleIDs = [
        "bun-user-data",
        "cargo-user-data",
        "conda-user-data",
        "gradle-user-configuration",
        "homebrew-installed-packages",
        "homebrew-user-configuration",
        "maven-user-configuration",
        "npm-global-installations",
        "npm-user-configuration",
        "pip-user-configuration",
        "pnpm-global-installations",
        "pnpm-user-configuration",
        "poetry-user-data",
        "poetry-virtual-environments",
        "uv-managed-data",
        "yarn-user-data",
    ]
}
