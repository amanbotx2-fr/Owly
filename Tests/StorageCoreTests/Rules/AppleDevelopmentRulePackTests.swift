import XCTest

@testable import StorageCore

final class AppleDevelopmentRulePackTests: XCTestCase {
    private let loader = RuleLoader()

    func testPackLoadsInDeterministicOrder() throws {
        let first = try loader.loadBundledRegistry()
        let second = try loader.loadBundledRegistry()
        let firstAppleRules = appleDevelopmentRules(in: first)
        let secondAppleRules = appleDevelopmentRules(in: second)

        XCTAssertEqual(firstAppleRules.count, 12)
        XCTAssertEqual(firstAppleRules, secondAppleRules)
        XCTAssertEqual(firstAppleRules.map(\.id), Self.expectedRuleOrder)
        XCTAssertEqual(
            Set(firstAppleRules.map(\.application)),
            Self.expectedApplications
        )
    }

    func testEveryAppleDevelopmentRuleHasCompleteVersionTwoMetadata() throws {
        let rules = appleDevelopmentRules(
            in: try loader.loadBundledRegistry()
        )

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
            XCTAssertGreaterThan(rule.confidence, 0.9, rule.id)
            XCTAssertLessThan(rule.confidence, 1, rule.id)
            XCTAssertFalse(rule.references?.isEmpty ?? true, rule.id)
        }
    }

    func testSafetyMetadataMatchesAppleDevelopmentPolicy() throws {
        let rules = appleDevelopmentRules(
            in: try loader.loadBundledRegistry()
        )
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
                id: "legacy-apple-development",
                overrides: ["pathPatterns": ["/legacy-apple-development"]]
            )
        )
        let combined = try RuleRegistry(rules: bundled.rules + [legacy])

        XCTAssertEqual(combined.count, bundled.count + 1)
        XCTAssertEqual(
            combined.metadata(forIdentifier: legacy.id)?.version,
            RuleSchema.version1MetadataVersion
        )
    }

    private func appleDevelopmentRules(
        in registry: RuleRegistry
    ) -> [Rule] {
        registry.rules.filter {
            Self.expectedApplications.contains($0.application)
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

private extension AppleDevelopmentRulePackTests {
    static let expectedApplications: Set<String> = [
        "Apple Code Signing",
        "Apple Simulator",
        "Swift Package Manager",
        "Xcode",
    ]

    static let expectedRuleOrder = [
        "apple-simulator-caches",
        "apple-simulator-devices",
        "apple-simulator-logs",
        "apple-simulator-runtimes",
        "swiftpm-shared-cache",
        "xcode-archives",
        "xcode-derived-data",
        "xcode-device-support",
        "xcode-documentation-cache",
        "xcode-managed-data",
        "xcode-provisioning-profiles",
        "xcode-signing-keychains",
    ]

    static let safeRuleIDs = [
        "swiftpm-shared-cache",
        "xcode-derived-data",
        "xcode-documentation-cache",
    ]

    static let reviewRuleIDs = [
        "apple-simulator-caches",
        "apple-simulator-devices",
        "apple-simulator-logs",
        "apple-simulator-runtimes",
        "xcode-archives",
        "xcode-device-support",
    ]

    static let protectedRuleIDs = [
        "xcode-managed-data",
        "xcode-provisioning-profiles",
        "xcode-signing-keychains",
    ]
}
