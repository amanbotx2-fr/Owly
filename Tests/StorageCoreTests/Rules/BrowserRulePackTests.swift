import Foundation
import XCTest

@testable import StorageCore

final class BrowserRulePackTests: XCTestCase {
    private let loader = RuleLoader()

    func testBundledPackCoversEverySupportedBrowserInDeterministicOrder() throws {
        let first = try loader.loadBundledRegistry()
        let second = try loader.loadBundledRegistry()
        let supportedApplications = Set(Self.supportedBrowsers + ["Web Browsers"])
        let firstBrowserRules = first.rules.filter {
            supportedApplications.contains($0.application)
        }
        let secondBrowserRules = second.rules.filter {
            supportedApplications.contains($0.application)
        }

        XCTAssertEqual(firstBrowserRules.count, 39)
        XCTAssertEqual(firstBrowserRules, secondBrowserRules)
        XCTAssertEqual(firstBrowserRules.map(\.id), Self.expectedRuleOrder)
        XCTAssertEqual(
            Set(firstBrowserRules.map(\.application)),
            supportedApplications
        )
    }

    func testEveryBundledRuleHasCompleteConservativeMetadata() throws {
        let registry = try loader.loadBundledRegistry()

        for rule in registry.rules {
            XCTAssertEqual(rule.schemaVersion, .version2, rule.id)
            XCTAssertFalse(rule.id.isEmpty, rule.id)
            XCTAssertFalse(rule.displayName.isEmpty, rule.id)
            XCTAssertFalse(rule.application.isEmpty, rule.id)
            XCTAssertFalse(rule.version.isEmpty, rule.id)
            XCTAssertFalse(rule.author.isEmpty, rule.id)
            XCTAssertFalse(rule.owner.isEmpty, rule.id)
            XCTAssertFalse(rule.description.isEmpty, rule.id)
            XCTAssertFalse(rule.explanation.isEmpty, rule.id)
            XCTAssertFalse(rule.purpose.isEmpty, rule.id)
            XCTAssertFalse(rule.cleanupStrategy?.isEmpty ?? true, rule.id)
            XCTAssertEqual(rule.supportedMacOSVersions.minimum, "13.0", rule.id)
            XCTAssertNil(rule.supportedMacOSVersions.maximum, rule.id)
            XCTAssertGreaterThan(rule.confidence, 0.5, rule.id)
            XCTAssertLessThan(rule.confidence, 1, rule.id)
            XCTAssertTrue(
                RuleSchema.supportedPriorityRange.contains(rule.priority),
                rule.id
            )
            XCTAssertFalse(rule.references?.isEmpty ?? true, rule.id)
        }
    }

    func testPackContainsSafeReviewAndProtectedKnowledgeForEveryStorageKind() throws {
        let registry = try loader.loadBundledRegistry()
        let rulesByID = Dictionary(
            uniqueKeysWithValues: registry.rules.map { ($0.id, $0) }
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

        XCTAssertEqual(rulesByID["browser-downloads"]?.category, .downloads)
        XCTAssertEqual(rulesByID["firefox-profile-data"]?.category, .applicationData)
        XCTAssertTrue(
            rulesByID["firefox-profile-data"]?.description.contains("cookies") == true
        )
    }

    func testPackHasNoDuplicateIdentifiersOrPatterns() throws {
        let registry = try loader.loadBundledRegistry()
        let identifiers = registry.rules.map(\.id)
        let patterns = registry.rules.flatMap(\.pathPatterns)

        XCTAssertEqual(Set(identifiers).count, identifiers.count)
        XCTAssertEqual(Set(patterns).count, patterns.count)
        let report = loader.bundledRulesValidationReport()
        XCTAssertTrue(report.isValid)
        XCTAssertEqual(report.discoveredFileCount, registry.count)
        XCTAssertEqual(report.validRuleCount, registry.count)
    }

    func testVersionOneRuleCanBeIndexedAlongsideBrowserPack() throws {
        let bundled = try loader.loadBundledRegistry()
        let legacy = try loader.loadRule(
            from: RuleFixtures.jsonData(
                id: "legacy-browser-rule",
                overrides: ["pathPatterns": ["/legacy-browser"]]
            )
        )
        let combined = try RuleRegistry(rules: bundled.rules + [legacy])

        XCTAssertEqual(combined.count, bundled.count + 1)
        XCTAssertEqual(
            combined.metadata(forIdentifier: legacy.id)?.version,
            RuleSchema.version1MetadataVersion
        )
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

private extension BrowserRulePackTests {
    static let supportedBrowsers = [
        "Google Chrome",
        "Chromium",
        "Microsoft Edge",
        "Brave Browser",
        "Firefox",
        "Safari",
        "Arc Browser",
    ]

    static let expectedRuleOrder = [
        "arc-authentication-data",
        "arc-cache",
        "arc-crash-reports",
        "arc-gpu-cache",
        "arc-profile-data",
        "arc-session-storage",
        "brave-authentication-data",
        "brave-cache",
        "brave-crash-reports",
        "brave-gpu-cache",
        "brave-profile-data",
        "brave-session-storage",
        "chromium-authentication-data",
        "chromium-cache",
        "chromium-crash-reports",
        "chromium-gpu-cache",
        "chromium-profile-data",
        "chromium-session-storage",
        "firefox-cache",
        "firefox-crash-reports",
        "firefox-profile-data",
        "chrome-authentication-data",
        "chrome-cache",
        "chrome-crash-reports",
        "chrome-gpu-cache",
        "chrome-profile-data",
        "chrome-session-storage",
        "edge-authentication-data",
        "edge-cache",
        "edge-crash-reports",
        "edge-gpu-cache",
        "edge-profile-data",
        "edge-session-storage",
        "safari-authentication-data",
        "safari-cache",
        "safari-crash-reports",
        "safari-profile-data",
        "safari-session-storage",
        "browser-downloads",
    ]

    static let safeRuleIDs = [
        "arc-cache",
        "arc-crash-reports",
        "arc-gpu-cache",
        "brave-cache",
        "brave-crash-reports",
        "brave-gpu-cache",
        "chromium-cache",
        "chromium-crash-reports",
        "chromium-gpu-cache",
        "firefox-cache",
        "firefox-crash-reports",
        "chrome-cache",
        "chrome-crash-reports",
        "chrome-gpu-cache",
        "edge-cache",
        "edge-crash-reports",
        "edge-gpu-cache",
        "safari-cache",
        "safari-crash-reports",
    ]

    static let reviewRuleIDs = [
        "arc-session-storage",
        "brave-session-storage",
        "chromium-session-storage",
        "chrome-session-storage",
        "edge-session-storage",
        "safari-session-storage",
        "browser-downloads",
    ]

    static let protectedRuleIDs = [
        "arc-authentication-data",
        "arc-profile-data",
        "brave-authentication-data",
        "brave-profile-data",
        "chromium-authentication-data",
        "chromium-profile-data",
        "firefox-profile-data",
        "chrome-authentication-data",
        "chrome-profile-data",
        "edge-authentication-data",
        "edge-profile-data",
        "safari-authentication-data",
        "safari-profile-data",
    ]
}
