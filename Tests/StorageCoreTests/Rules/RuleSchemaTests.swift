import Foundation
import XCTest

@testable import StorageCore

final class RuleSchemaTests: XCTestCase {
    func testRuleFileRoundTripPreservesFlatVersionedSchema() throws {
        let ruleFile = RuleFixtures.ruleFile()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]

        let data = try encoder.encode(ruleFile)
        let decoded = try JSONDecoder().decode(RuleFile.self, from: data)
        let json = try XCTUnwrap(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )

        XCTAssertEqual(decoded, ruleFile)
        XCTAssertEqual(json["schemaVersion"] as? Int, 1)
        XCTAssertEqual(json["category"] as? String, "build-artifact")
        XCTAssertEqual(json["riskLevel"] as? String, "safe")
        XCTAssertEqual(json["safeToDelete"] as? Bool, true)
        XCTAssertNil(json["name"])
    }

    func testValidatedRuleFileConvertsWithoutLosingSchemaMetadata() {
        let ruleFile = RuleFixtures.ruleFile()
        let rule = ruleFile.rule

        XCTAssertEqual(rule.id, ruleFile.id)
        XCTAssertEqual(rule.schemaVersion, ruleFile.schemaVersion)
        XCTAssertEqual(rule.name, ruleFile.application)
        XCTAssertEqual(rule.application, ruleFile.application)
        XCTAssertEqual(rule.category, ruleFile.category)
        XCTAssertEqual(rule.pathPatterns, ruleFile.pathPatterns)
        XCTAssertEqual(rule.owner, ruleFile.owner)
        XCTAssertEqual(rule.purpose, ruleFile.purpose)
        XCTAssertEqual(rule.explanation, ruleFile.explanation)
        XCTAssertEqual(rule.riskLevel, ruleFile.riskLevel)
        XCTAssertEqual(rule.cleanupStrategy, ruleFile.cleanupStrategy)
        XCTAssertEqual(rule.confidence, ruleFile.confidence)
        XCTAssertEqual(rule.safeToDelete, ruleFile.safeToDelete)
        XCTAssertEqual(rule.references, ruleFile.references)
        XCTAssertNil(rule.estimatedRecoverableBytes)
    }

    func testRuleVersionDecodesFutureValuesForTypedValidation() throws {
        let futureVersion = try JSONDecoder().decode(
            RuleVersion.self,
            from: Data("2".utf8)
        )

        XCTAssertEqual(futureVersion.rawValue, 2)
        XCTAssertFalse(RuleSchema.supports(futureVersion))
        XCTAssertTrue(RuleSchema.supports(.version1))
        XCTAssertEqual(RuleSchema.currentVersion, .version1)
        XCTAssertEqual(RuleSchema.supportedVersions, [.version1])
    }

    func testRuleCategoriesExposeStableJSONValues() {
        XCTAssertEqual(
            RuleCategory.allCases,
            [
                .cache,
                .buildArtifact,
                .applicationData,
                .developerTool,
                .downloads,
                .media,
                .logs,
                .system,
                .userData,
                .other,
            ]
        )
        XCTAssertEqual(RuleCategory.buildArtifact.rawValue, "build-artifact")
        XCTAssertEqual(RuleCategory.applicationData.rawValue, "application-data")
        XCTAssertEqual(RuleCategory.developerTool.rawValue, "developer-tool")
        XCTAssertEqual(RuleCategory.userData.rawValue, "user-data")
    }

    func testRuleDecodesPreSchemaJSONWithConservativeDefaults() throws {
        let data = Data(
            #"""
            {
              "id": "legacy-rule",
              "name": "Legacy App",
              "pathPatterns": ["/legacy/path"],
              "owner": "Legacy Owner",
              "purpose": "Legacy purpose",
              "explanation": "Legacy explanation",
              "riskLevel": "review",
              "cleanupStrategy": null,
              "estimatedRecoverableBytes": null
            }
            """#.utf8
        )

        let rule = try JSONDecoder().decode(Rule.self, from: data)

        XCTAssertEqual(rule.schemaVersion, .version1)
        XCTAssertEqual(rule.application, "Legacy App")
        XCTAssertEqual(rule.category, .other)
        XCTAssertEqual(rule.confidence, 1)
        XCTAssertFalse(rule.safeToDelete)
        XCTAssertNil(rule.references)
    }
}
