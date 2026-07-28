import XCTest

@testable import StorageCore

final class RecommendationEngineTests: XCTestCase {
    func testSafeRuleProducesSafeToCleanRecommendation() throws {
        let resolution = try makeResolution(
            category: .cache,
            riskLevel: .safe,
            safeToDelete: true
        )

        let recommendations = RecommendationEngine().recommendations(
            for: resolution,
            estimatedRecoverableBytes: 512
        )
        let recommendation = try XCTUnwrap(recommendations.first)

        XCTAssertEqual(recommendations.count, 1)
        XCTAssertEqual(recommendation.kind, .safeToClean)
        XCTAssertEqual(recommendation.kind.title, "Safe to clean")
        XCTAssertEqual(recommendation.nodeIdentifier, resolution.nodeIdentifier)
        XCTAssertEqual(recommendation.path, resolution.matchedPath)
        XCTAssertEqual(recommendation.ruleIdentifier, resolution.resolvedRuleIdentifier)
        XCTAssertEqual(recommendation.details, resolution.ruleMetadata.explanation)
        XCTAssertEqual(
            recommendation.removalImpact,
            resolution.ruleMetadata.cleanupStrategy
        )
        XCTAssertEqual(recommendation.riskLevel, .safe)
        XCTAssertTrue(recommendation.safeToDelete)
        XCTAssertEqual(recommendation.estimatedRecoverableBytes, 512)
    }

    func testProtectedAndReviewMetadataProduceCautiousRecommendations() throws {
        let critical = try makeResolution(
            category: .userData,
            riskLevel: .critical,
            safeToDelete: false
        )
        let review = try makeResolution(
            category: .downloads,
            riskLevel: .review,
            safeToDelete: true
        )
        let manual = try makeResolution(
            category: .applicationData,
            riskLevel: .safe,
            safeToDelete: false
        )
        let engine = RecommendationEngine()

        XCTAssertEqual(
            engine.recommendations(
                for: critical,
                estimatedRecoverableBytes: 0
            ).map(\.kind),
            [.keep]
        )
        XCTAssertEqual(
            engine.recommendations(
                for: review,
                estimatedRecoverableBytes: 128
            ).map(\.kind),
            [.review]
        )
        XCTAssertEqual(
            engine.recommendations(
                for: manual,
                estimatedRecoverableBytes: 0
            ).map(\.kind),
            [.requiresManualVerification]
        )
    }

    func testSystemCategoryProducesSystemManagedRecommendation() throws {
        let resolution = try makeResolution(
            category: .system,
            riskLevel: .safe,
            safeToDelete: true
        )

        let recommendation = try XCTUnwrap(
            RecommendationEngine().recommendations(
                for: resolution,
                estimatedRecoverableBytes: 64
            ).first
        )

        XCTAssertEqual(recommendation.kind, .systemManaged)
        XCTAssertEqual(recommendation.kind.title, "System managed")
    }

    func testRecommendationIsCodableHashableAndDeterministic() throws {
        let resolution = try makeResolution(
            category: .cache,
            riskLevel: .safe,
            safeToDelete: true
        )
        let engine = RecommendationEngine()

        let first = try XCTUnwrap(
            engine.recommendations(
                for: resolution,
                estimatedRecoverableBytes: 1_024
            ).first
        )
        let second = try XCTUnwrap(
            engine.recommendations(
                for: resolution,
                estimatedRecoverableBytes: 1_024
            ).first
        )
        let decoded = try JSONDecoder().decode(
            IntelligenceRecommendation.self,
            from: JSONEncoder().encode(first)
        )

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.id, second.id)
        XCTAssertEqual(first, decoded)
        XCTAssertEqual(Set([first, second, decoded]).count, 1)
        XCTAssertEqual(
            IntelligenceRecommendation.Kind.allCases,
            [
                .keep,
                .review,
                .safeToClean,
                .requiresManualVerification,
                .systemManaged,
            ]
        )
    }

    private func makeResolution(
        category: RuleCategory,
        riskLevel: RiskLevel,
        safeToDelete: Bool
    ) throws -> RuleResolution {
        let rule = try IntelligenceFixtures.compiledRule(
            id: "recommendation-rule",
            application: "Recommendation App",
            owner: "Recommendation Owner",
            category: category,
            explanation: "Rule-authored recommendation details.",
            riskLevel: riskLevel,
            cleanupStrategy: "Rule-authored cleanup strategy.",
            safeToDelete: safeToDelete,
            pattern: "/item"
        )
        return IntelligenceFixtures.resolution(
            nodeIdentifier: "/item",
            matchedPath: "/item",
            rule: rule
        )
    }
}
