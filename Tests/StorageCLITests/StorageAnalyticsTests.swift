import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class StorageAnalyticsTests: XCTestCase {
    func testMixedAnalysisAggregatesCoverageApplicationsRulesAndRecommendations() throws {
        let analytics = StorageAnalyticsBuilder().build(
            from: try AnalyticsFixtures.mixedAnalysis()
        )

        assertMixedApplications(analytics)
        assertMixedCoverageAndRecommendations(analytics)
        assertMixedRules(analytics)
    }

    private func assertMixedApplications(_ analytics: StorageAnalytics) {
        XCTAssertEqual(analytics.detectedApplications, ["Google Chrome", "Xcode"])
        XCTAssertEqual(
            analytics.largestApplications,
            [
                ApplicationStatistics(
                    application: "Google Chrome",
                    recognizedNodes: 3,
                    logicalBytes: 350
                ),
                ApplicationStatistics(
                    application: "Xcode",
                    recognizedNodes: 1,
                    logicalBytes: 300
                ),
            ]
        )
    }

    private func assertMixedCoverageAndRecommendations(_ analytics: StorageAnalytics) {
        XCTAssertEqual(
            analytics.coverage,
            CoverageStatistics(
                recognizedNodes: 4,
                unknownNodes: 5,
                percentage: 44.44
            )
        )
        XCTAssertEqual(
            analytics.recommendations,
            RecommendationStatistics(
                safeBytes: 150,
                reviewBytes: 300,
                keepBytes: 200,
                unknownBytes: 400
            )
        )
    }

    private func assertMixedRules(_ analytics: StorageAnalytics) {
        XCTAssertEqual(analytics.rules.matchedRuleCount, 3)
        XCTAssertEqual(analytics.rules.totalMatchCount, 4)
        XCTAssertEqual(
            analytics.rules.mostCommonRules,
            [
                RuleMatchStatistics(
                    ruleIdentifier: "chrome-cache",
                    matchCount: 2
                ),
                RuleMatchStatistics(
                    ruleIdentifier: "chrome-profile",
                    matchCount: 1
                ),
                RuleMatchStatistics(
                    ruleIdentifier: "xcode-archives",
                    matchCount: 1
                ),
            ]
        )
    }

    func testEmptyScanHasOneUnknownRootAndZeroCoverage() {
        let analytics = StorageAnalyticsBuilder().build(
            from: AnalyticsFixtures.emptyAnalysis()
        )

        XCTAssertEqual(analytics.detectedApplications, [])
        XCTAssertEqual(analytics.largestApplications, [])
        XCTAssertEqual(
            analytics.coverage,
            CoverageStatistics(
                recognizedNodes: 0,
                unknownNodes: 1,
                percentage: 0
            )
        )
        XCTAssertEqual(
            analytics.recommendations,
            RecommendationStatistics(
                safeBytes: 0,
                reviewBytes: 0,
                keepBytes: 0,
                unknownBytes: 0
            )
        )
        XCTAssertEqual(analytics.rules.matchedRuleCount, 0)
        XCTAssertEqual(analytics.rules.totalMatchCount, 0)
        XCTAssertEqual(analytics.rules.mostCommonRules, [])
    }

    func testAllUnknownAnalysisAttributesEachLogicalByteOnce() {
        let analytics = StorageAnalyticsBuilder().build(
            from: AnalyticsFixtures.unknownAnalysis(fileCount: 2)
        )

        XCTAssertEqual(analytics.coverage.recognizedNodes, 0)
        XCTAssertEqual(analytics.coverage.unknownNodes, 3)
        XCTAssertEqual(analytics.coverage.percentage, 0)
        XCTAssertEqual(analytics.recommendations.unknownBytes, 2)
        XCTAssertEqual(analytics.detectedApplications, [])
    }

    func testApplicationAndRuleSortingUseStableLexicalTieBreakers() throws {
        let analytics = StorageAnalyticsBuilder().build(
            from: try AnalyticsFixtures.tiedAnalysis()
        )

        XCTAssertEqual(
            analytics.largestApplications.map(\.application),
            ["Alpha", "Beta"]
        )
        XCTAssertEqual(
            analytics.rules.mostCommonRules.map(\.ruleIdentifier),
            ["alpha-rule", "beta-rule"]
        )
    }

    func testLargestApplicationOutputIsLimitedToTen() throws {
        let analytics = StorageAnalyticsBuilder().build(
            from: try AnalyticsFixtures.manyApplicationsAnalysis()
        )

        XCTAssertEqual(analytics.detectedApplications.count, 12)
        XCTAssertEqual(analytics.largestApplications.count, 10)
        XCTAssertEqual(analytics.rules.mostCommonRules.count, 10)
        XCTAssertEqual(
            analytics.largestApplications.map(\.logicalBytes),
            Array((3...12).reversed()).map(UInt64.init)
        )
    }

    func testLargeUnknownAnalysisRemainsCompleteAndDeterministic() {
        let analysis = AnalyticsFixtures.unknownAnalysis(fileCount: 100_000)
        let builder = StorageAnalyticsBuilder()

        let first = builder.build(from: analysis)
        let second = builder.build(from: analysis)

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.coverage.recognizedNodes, 0)
        XCTAssertEqual(first.coverage.unknownNodes, 100_001)
        XCTAssertEqual(first.recommendations.unknownBytes, 100_000)
    }

    func testFormatterProducesStableTerminalSummary() throws {
        let analytics = StorageAnalyticsBuilder().build(
            from: try AnalyticsFixtures.mixedAnalysis()
        )
        let formatter = AnalyticsFormatter()

        let output = formatter.render(analytics)

        XCTAssertTrue(output.hasPrefix("Owly Storage Intelligence Summary"))
        XCTAssertTrue(output.contains("Applications Detected\n  Google Chrome\n  Xcode"))
        XCTAssertTrue(output.contains("Recognized applications"))
        XCTAssertTrue(output.contains("Coverage"))
        XCTAssertTrue(output.contains("44.44%"))
        XCTAssertTrue(output.contains("Safe"))
        XCTAssertTrue(output.contains("150 B"))
        XCTAssertTrue(output.contains("Top Applications by Storage"))
        XCTAssertTrue(output.contains("Google Chrome"))
        XCTAssertTrue(output.contains("Most Common Rule Matches"))
        XCTAssertTrue(output.contains("chrome-cache"))
        XCTAssertTrue(output.contains("2 matches"))
        XCTAssertEqual(formatter.render(analytics), output)
    }

    func testFormatterAddsPackAndCustomRegistryStatisticsOnlyWhenPresent() throws {
        let base = try AnalyticsFixtures.mixedAnalysis()
        let report = RuleRuntimeReport(
            builtInRuleCount: 159,
            customRuleCount: 12,
            overrideCount: 3,
            disabledCount: 4,
            loadedFiles: ["company.yaml"],
            diagnostics: [],
            customRuleDirectory: "/Users/test/.config/owly/rules",
            packReport: PackRuntimeReport(
                packsDirectory: "/Users/test/.local/share/owly/packs",
                currentOwlyVersion: "1.0.0",
                packs: [
                    InstalledRulePack(
                        directoryName: "ai",
                        directoryPath: "/Users/test/.local/share/owly/packs/ai",
                        manifest: PackManifest(
                            id: "owly-rules-ai",
                            name: "AI",
                            version: "1.0.0",
                            description: "AI rules.",
                            author: "Owly",
                            license: "MIT",
                            homepage: "https://example.com/ai",
                            minimumOwlyVersion: "1.0.0"
                        ),
                        ruleCount: 28,
                        loadedFiles: ["ollama.yaml"],
                        status: .compatible,
                        diagnostics: []
                    )
                ]
            )
        )
        let analysis = StorageAnalysis(
            scanResult: base.scanResult,
            intelligenceResult: base.intelligenceResult,
            ruleRuntimeReport: report
        )

        let output = AnalyticsFormatter().render(
            StorageAnalyticsBuilder().build(from: analysis)
        )

        XCTAssertTrue(output.contains("Rule Sources"))
        XCTAssertTrue(output.contains("Built-in rules"))
        XCTAssertTrue(output.contains("Rule packs"))
        XCTAssertTrue(output.contains("Pack rules"))
        XCTAssertTrue(output.contains("28"))
        XCTAssertTrue(output.contains("Custom rules"))
        XCTAssertTrue(output.contains("Overrides"))
        XCTAssertTrue(output.contains("Disabled"))
    }
}
