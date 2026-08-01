import XCTest

@testable import StorageCore

final class StorageAttributionEngineTests: XCTestCase {
    func testAggregatesApplicationsRecommendationsRulesNodesAndCategories() throws {
        let report = StorageAttributionEngine().attribute(
            try AttributionFixtures.mixedAnalysis()
        )

        XCTAssertEqual(report.rootPath, AttributionFixtures.rootPath)
        XCTAssertEqual(report.totalBytes, 1_050)
        XCTAssertEqual(report.unattributedBytes, 300)
        XCTAssertEqual(report.unattributedNodes, 3)
        XCTAssertEqual(report.applications.map(\.name), ["Google Chrome", "Xcode"])

        let chrome = try XCTUnwrap(report.applications.first)
        XCTAssertEqual(chrome.id, "Google Chrome")
        XCTAssertEqual(chrome.totalBytes, 450)
        XCTAssertEqual(chrome.recoverableBytes, 150)
        XCTAssertEqual(chrome.safeBytes, 150)
        XCTAssertEqual(chrome.reviewBytes, 0)
        XCTAssertEqual(chrome.keepBytes, 200)
        XCTAssertEqual(chrome.unknownBytes, 100)
        XCTAssertEqual(chrome.matchedRules, ["chrome-cache", "chrome-profile"])
        XCTAssertEqual(chrome.matchedNodes, 4)
        XCTAssertEqual(chrome.unknownNodes, 2)
        XCTAssertEqual(chrome.coveragePercentage, 66.67)
        XCTAssertEqual(
            chrome.storageCategories.map(\.name),
            ["Application Data", "Cache"]
        )
        XCTAssertEqual(chrome.storageCategories.map(\.logicalBytes), [200, 150])

        let xcode = try XCTUnwrap(report.applications.last)
        XCTAssertEqual(xcode.totalBytes, 300)
        XCTAssertEqual(xcode.reviewBytes, 300)
        XCTAssertEqual(xcode.recoverableBytes, 0)
        XCTAssertEqual(xcode.coveragePercentage, 100)
    }

    func testUnknownDescendantsInheritOnlyMatchedAncestorApplication() throws {
        let report = StorageAttributionEngine().attribute(
            try AttributionFixtures.mixedAnalysis()
        )
        let chrome = try XCTUnwrap(report.applications.first)

        XCTAssertEqual(chrome.unknownBytes, 100)
        XCTAssertEqual(chrome.unknownNodes, 2)
        XCTAssertEqual(report.unattributedBytes, 300)
        XCTAssertEqual(report.unattributedNodes, 3)
    }

    func testApplicationsAndCategoriesUseDeterministicTieBreaking() throws {
        let report = StorageAttributionEngine().attribute(
            try AttributionFixtures.tiedAnalysis()
        )

        XCTAssertEqual(report.applications.map(\.name), ["Alpha", "Beta"])
        XCTAssertEqual(report.applications.map(\.totalBytes), [10, 10])

        let categoryReport = StorageAttributionEngine().attribute(
            try AttributionFixtures.tiedCategoryAnalysis()
        )
        XCTAssertEqual(
            categoryReport.applications.first?.storageCategories.map(\.name),
            ["Cache", "Logs"]
        )
    }

    func testEmptyAnalysisProducesAnImmutableEmptyReport() throws {
        let report = StorageAttributionEngine().attribute(
            AttributionFixtures.emptyAnalysis()
        )

        XCTAssertEqual(report.totalBytes, 0)
        XCTAssertEqual(report.unattributedBytes, 0)
        XCTAssertEqual(report.unattributedNodes, 1)
        XCTAssertEqual(report.applications, [])

        let data = try JSONEncoder().encode(report)
        XCTAssertEqual(
            try JSONDecoder().decode(ApplicationAttributionReport.self, from: data), report)
        XCTAssertEqual(Set([report, report]).count, 1)
    }

    func testRepeatedAttributionIsDeterministicAndDoesNotMutateAnalysis() throws {
        let analysis = try AttributionFixtures.mixedAnalysis()
        let original = analysis
        let engine = StorageAttributionEngine()

        let first = engine.attribute(analysis)
        let second = engine.attribute(analysis)

        XCTAssertEqual(first, second)
        XCTAssertEqual(analysis, original)
    }

    func testLargeAnalysisAttributesEveryNodeInLinearTraversalOrder() throws {
        let analysis = try AttributionFixtures.largeAnalysis(fileCount: 10_000)
        let report = StorageAttributionEngine().attribute(analysis)
        let application = try XCTUnwrap(report.applications.first)

        XCTAssertEqual(report.applications.count, 1)
        XCTAssertEqual(application.totalBytes, 10_000)
        XCTAssertEqual(application.safeBytes, 10_000)
        XCTAssertEqual(application.recoverableBytes, 10_000)
        XCTAssertEqual(application.matchedNodes, 10_000)
        XCTAssertEqual(application.unknownNodes, 0)
        XCTAssertEqual(application.coveragePercentage, 100)
    }
}
