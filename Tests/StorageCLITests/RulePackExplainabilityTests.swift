import Foundation
import XCTest

@testable import StorageCLI
@testable import StorageCore

final class RulePackExplainabilityTests: XCTestCase {
    func testRulePackSourceIncludesPackIdentifier() throws {
        let packRule = Rule(
            id: "pack-cache",
            schemaVersion: .version2,
            application: "Pack Tool",
            owner: "Pack Author",
            category: .cache,
            purpose: "Stores reproducible pack cache.",
            explanation: "The pack tool recreates this cache.",
            riskLevel: .safe,
            cleanupStrategy: "Remove the reproducible cache.",
            confidence: 0.97,
            safeToDelete: true,
            pathPatterns: [ExplainCommandFixtures.applicationPath],
            references: nil,
            displayName: "Pack Cache",
            version: "1.0.0",
            author: "Pack Author",
            supportedMacOSVersions: .all,
            description: "Pack-managed cache storage.",
            priority: 100,
            source: .rulePack,
            sourceIdentifier: "owly-rules-test"
        )
        let result = ExplainCommandFixtures.applicationResult()
        let engine = StorageEngine(
            configuration: StorageEngineConfiguration(
                ruleSource: .provided([packRule])
            ),
            scanner: ExplainCommandScannerStub(behavior: .success(result)),
            resultIdentifier: { ExplainCommandFixtures.intelligenceID },
            currentDate: { ExplainCommandFixtures.generatedAt }
        )
        let analysis = try waitForCLIResult {
            try await engine.analyze(path: URL(fileURLWithPath: result.root.path))
        }

        let explanation = ExplanationBuilder().buildRequestedExplanation(from: analysis)
        let output = ExplanationFormatter().render(explanation, verbosity: .normal)

        XCTAssertEqual(explanation.ruleSource, .rulePack)
        XCTAssertEqual(explanation.ruleSourceIdentifier, "owly-rules-test")
        XCTAssertTrue(output.contains("Rule Pack"))
        XCTAssertTrue(output.contains("owly-rules-test"))
    }
}
