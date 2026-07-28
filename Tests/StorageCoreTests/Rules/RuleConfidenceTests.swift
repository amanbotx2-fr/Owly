import XCTest

@testable import StorageCore

final class RuleConfidenceTests: XCTestCase {
    private let compiler = RuleCompiler()
    private let confidenceEngine = RuleConfidenceEngine()
    private let riskEngine = RuleRiskEngine()

    func testConfidenceEnginePropagatesMetadataWithoutAdjustment() throws {
        for confidence in [0, 0.42, 1] {
            let rule = try compileRule(
                id: "confidence-\(confidence)",
                confidence: confidence
            )

            XCTAssertEqual(
                confidenceEngine.confidence(for: rule),
                confidence
            )
        }
    }

    func testRiskEnginePropagatesRiskAndSafetyWithoutInference() throws {
        let declarations: [(RiskLevel, Bool)] = [
            (.safe, true),
            (.review, false),
            (.critical, true),
        ]

        for (riskLevel, safeToDelete) in declarations {
            let rule = try compileRule(
                id: "\(riskLevel.rawValue)-\(safeToDelete)",
                riskLevel: riskLevel,
                safeToDelete: safeToDelete
            )

            XCTAssertEqual(riskEngine.riskLevel(for: rule), riskLevel)
            XCTAssertEqual(
                riskEngine.safeToDelete(for: rule),
                safeToDelete
            )
        }
    }

    func testFinalResolutionPropagatesOnlySelectedRuleMetadata() throws {
        let broad = try compileRule(
            id: "broad",
            category: .cache,
            riskLevel: .safe,
            confidence: 0.25,
            safeToDelete: false,
            patterns: ["/root/"]
        )
        let exact = try compileRule(
            id: "exact",
            category: .logs,
            riskLevel: .critical,
            confidence: 0.61,
            safeToDelete: true,
            patterns: ["/root/alpha/deep/leaf.bin"]
        )
        let rules = [broad, exact]
        let matches = RuleResolver().resolve(
            tree: Tree(root: TreeFixtures.sampleRoot()),
            rules: rules
        )

        let resolutions = try RuleConflictResolver().resolve(
            matches: matches,
            rules: rules
        )
        let leaf = try XCTUnwrap(
            resolutions.first {
                $0.matchedPath == "/root/alpha/deep/leaf.bin"
            }
        )

        XCTAssertEqual(leaf.resolvedRuleIdentifier, "exact")
        XCTAssertEqual(leaf.category, .logs)
        XCTAssertEqual(leaf.riskLevel, .critical)
        XCTAssertEqual(leaf.confidence, 0.61)
        XCTAssertTrue(leaf.safeToDelete)
    }

    private func compileRule(
        id: String,
        category: RuleCategory = .other,
        riskLevel: RiskLevel = .safe,
        confidence: Double = 1,
        safeToDelete: Bool = true,
        patterns: [String] = ["/root"]
    ) throws -> CompiledRule {
        try compiler.compile(
            RuleFixtures.ruleFile(
                id: id,
                application: id,
                owner: "Owly Tests",
                category: category,
                riskLevel: riskLevel,
                confidence: confidence,
                safeToDelete: safeToDelete,
                pathPatterns: patterns
            ).rule
        )
    }
}
