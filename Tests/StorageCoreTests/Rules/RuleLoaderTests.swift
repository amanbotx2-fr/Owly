import Foundation
import XCTest

@testable import StorageCore

final class RuleLoaderTests: XCTestCase {
    private let loader = RuleLoader()

    func testDecodesValidRuleDataIntoTypedRule() throws {
        let rule = try loader.loadRule(from: RuleFixtures.jsonData())

        XCTAssertEqual(rule.id, "xcode-derived-data")
        XCTAssertEqual(rule.schemaVersion, .version1)
        XCTAssertEqual(rule.application, "Xcode")
        XCTAssertEqual(rule.category, .buildArtifact)
        XCTAssertEqual(rule.riskLevel, .safe)
        XCTAssertEqual(rule.confidence, 0.98)
        XCTAssertTrue(rule.safeToDelete)
        XCTAssertEqual(
            rule.pathPatterns,
            ["~/Library/Developer/Xcode/DerivedData/"]
        )
    }

    func testRejectsMalformedJSON() {
        let data = Data(#"{"id":"broken""#.utf8)

        XCTAssertThrowsError(
            try loader.loadRule(from: data, source: "broken.json")
        ) { error in
            XCTAssertEqual(
                error as? RuleError,
                .malformedJSON(source: "broken.json")
            )
        }
    }

    func testRejectsMissingRequiredJSONField() throws {
        let data = try RuleFixtures.jsonData(removing: ["explanation"])

        XCTAssertThrowsError(
            try loader.loadRule(from: data, source: "missing.json")
        ) { error in
            XCTAssertEqual(
                error as? RuleError,
                .missingRequiredField(
                    field: "explanation",
                    source: "missing.json"
                )
            )
        }
    }

    func testRejectsUnknownEnumValues() throws {
        let invalidCategory = try RuleFixtures.jsonData(category: "unknown-category")
        let invalidRisk = try RuleFixtures.jsonData(riskLevel: "unknown-risk")

        XCTAssertThrowsError(
            try loader.loadRule(from: invalidCategory, source: "category.json")
        ) { error in
            XCTAssertEqual(
                error as? RuleError,
                .invalidEnumValue(
                    field: "category",
                    value: "unknown-category",
                    source: "category.json"
                )
            )
        }
        XCTAssertThrowsError(
            try loader.loadRule(from: invalidRisk, source: "risk.json")
        ) { error in
            XCTAssertEqual(
                error as? RuleError,
                .invalidEnumValue(
                    field: "riskLevel",
                    value: "unknown-risk",
                    source: "risk.json"
                )
            )
        }
    }

    func testRejectsUnsupportedVersionAfterDecoding() throws {
        let data = try RuleFixtures.jsonData(schemaVersion: 3)

        XCTAssertThrowsError(try loader.loadRule(from: data)) { error in
            XCTAssertEqual(
                error as? RuleError,
                .unsupportedSchemaVersion(
                    version: 3,
                    ruleID: "xcode-derived-data"
                )
            )
        }
    }

    func testDecodesVersionTwoMetadata() throws {
        let rule = try loader.loadRule(
            from: RuleFixtures.jsonData(schemaVersion: 2)
        )

        XCTAssertEqual(rule.schemaVersion, .version2)
        XCTAssertEqual(rule.displayName, "Xcode Derived Data")
        XCTAssertEqual(rule.version, "1.0.0")
        XCTAssertEqual(rule.author, "Owly contributors")
        XCTAssertEqual(
            rule.supportedMacOSVersions,
            SupportedMacOSVersions(minimum: "13.0", maximum: "26.0")
        )
        XCTAssertEqual(rule.description, "Reproducible Xcode build products.")
        XCTAssertEqual(rule.priority, 100)
    }

    func testLoadsOneRuleFile() throws {
        let directory = try RuleTestDirectory()
        let ruleURL = try directory.write(
            RuleFixtures.jsonData(),
            to: "xcode.json"
        )

        let rule = try loader.loadRule(at: ruleURL)

        XCTAssertEqual(rule.id, "xcode-derived-data")
        XCTAssertEqual(rule.application, "Xcode")
    }

    func testLoadsMultipleRuleFilesInSuppliedOrder() throws {
        let directory = try RuleTestDirectory()
        let dockerURL = try directory.write(
            RuleFixtures.jsonData(
                id: "docker-cache",
                overrides: [
                    "application": "Docker",
                    "owner": "Docker",
                    "category": "cache",
                    "pathPatterns": ["~/Library/Containers/com.docker.docker/"],
                ]
            ),
            to: "docker.json"
        )
        let xcodeURL = try directory.write(
            RuleFixtures.jsonData(),
            to: "xcode.json"
        )

        let rules = try loader.loadRules(at: [xcodeURL, dockerURL])

        XCTAssertEqual(rules.map(\.id), ["xcode-derived-data", "docker-cache"])
    }

    func testDirectoryLoadingIsDeterministicAndIgnoresNonJSONFiles() throws {
        let directory = try RuleTestDirectory()
        _ = try directory.write(
            RuleFixtures.jsonData(),
            to: "z-xcode.json"
        )
        _ = try directory.write(
            RuleFixtures.jsonData(
                id: "docker-cache",
                overrides: [
                    "application": "Docker",
                    "owner": "Docker",
                    "category": "cache",
                    "pathPatterns": ["~/Library/Containers/com.docker.docker/"],
                ]
            ),
            to: "a-docker.json"
        )
        _ = try directory.write(Data("Documentation".utf8), to: "README.md")

        let rules = try loader.loadRules(in: directory.url)

        XCTAssertEqual(rules.map(\.id), ["docker-cache", "xcode-derived-data"])
    }

    func testEmptyRulesDirectoryReturnsNoRules() throws {
        let directory = try RuleTestDirectory()

        XCTAssertEqual(try loader.loadRules(in: directory.url), [])
    }

    func testMultipleFileLoadingRejectsDuplicateIDs() throws {
        let directory = try RuleTestDirectory()
        let firstURL = try directory.write(
            RuleFixtures.jsonData(),
            to: "first.json"
        )
        let secondURL = try directory.write(
            RuleFixtures.jsonData(
                overrides: [
                    "pathPatterns": ["~/Library/Caches/com.apple.dt.Xcode/"]
                ]
            ),
            to: "second.json"
        )

        XCTAssertThrowsError(
            try loader.loadRules(at: [firstURL, secondURL])
        ) { error in
            XCTAssertEqual(
                error as? RuleError,
                .duplicateRuleID("xcode-derived-data")
            )
        }
    }

    func testBundledRulesDirectoryLoadsWithoutTreatingReadmeAsRule() throws {
        let rules = try loader.loadBundledRules()

        XCTAssertEqual(rules.count, 51)
        XCTAssertEqual(rules.first?.id, "arc-authentication-data")
        XCTAssertEqual(rules.last?.id, "xcode-signing-keychains")
        XCTAssertTrue(rules.allSatisfy { $0.schemaVersion == .version2 })
    }

}
