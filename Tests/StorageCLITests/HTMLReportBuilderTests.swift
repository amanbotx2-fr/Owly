import XCTest

@testable import StorageCLI
@testable import StorageCore

final class HTMLReportBuilderTests: XCTestCase {
    func testBuilderReusesReportAnalyticsAttributionAndExplainability() throws {
        let analysis = try ReportTestFixtures.analysis()
        let report = ReportBuilder().build(
            from: analysis,
            generatedAt: ReportTestFixtures.generatedAt
        )
        let document = HTMLReportBuilder().build(
            report: report,
            from: analysis,
            ruleRuntimeReport: ReportTestFixtures.runtimeReport()
        )

        XCTAssertEqual(document.report, report)
        XCTAssertEqual(document.scanCompletedAt, analysis.scanResult.completedAt)
        XCTAssertEqual(document.owlyVersion, OwlyCore.version)
        XCTAssertEqual(document.attribution.applications, document.applications.map(\.attribution))
        XCTAssertEqual(document.analytics.coverage.recognizedNodes, 8)
        XCTAssertEqual(document.ruleSources.builtInRules, 159)
        XCTAssertEqual(document.ruleSources.customRules, 3)
        XCTAssertTrue(
            document.applications.contains { application in
                application.explanations.map(\.matchedRuleIdentifier).contains("alpha-cache")
            })
    }

    func testRecoverableItemsUseSizePathAndRuleOrdering() throws {
        let document = try ReportTestFixtures.htmlDocument()
        let values = document.largestRecoverableItems

        XCTAssertEqual(
            values.map { $0.estimatedRecoveryBytes ?? 0 },
            values.map { $0.estimatedRecoveryBytes ?? 0 }.sorted(by: >)
        )
        XCTAssertEqual(values.first?.matchedPath, CleanCommandFixtures.cachePath)
        XCTAssertTrue(values.allSatisfy { ($0.estimatedRecoveryBytes ?? 0) > 0 })
    }

    func testPermissionWarningsRetainDiagnosticsInDeterministicOrder() throws {
        let source = CleanCommandFixtures.scanResult()
        let scan = ScanResult(
            id: source.id,
            root: source.root,
            summary: source.summary,
            startedAt: source.startedAt,
            completedAt: source.completedAt,
            durationInSeconds: source.durationInSeconds,
            diagnostics: [
                diagnostic(path: "/workspace/z-protected", posix: 13),
                diagnostic(path: "/workspace/a-protected", posix: 1),
            ]
        )
        let analysis = try ReportTestFixtures.analysis(scanResult: scan)
        let report = ReportBuilder().build(
            from: analysis,
            generatedAt: ReportTestFixtures.generatedAt
        )
        let document = HTMLReportBuilder().build(
            report: report,
            from: analysis
        )

        XCTAssertEqual(
            document.warnings.map(\.path),
            ["/workspace/a-protected", "/workspace/z-protected"]
        )
        XCTAssertEqual(document.warnings.first?.api, .contentsOfDirectory)
        XCTAssertEqual(document.warnings.first?.posixErrorCode, 1)
    }

    func testEmptyAndRepeatedBuildsRemainCompleteAndDeterministic() throws {
        let analysis = try ReportTestFixtures.analysis(
            scanResult: CleanCommandFixtures.emptyScanResult(),
            rules: []
        )
        let report = ReportBuilder().build(
            from: analysis,
            generatedAt: ReportTestFixtures.generatedAt
        )
        let builder = HTMLReportBuilder()

        let first = builder.build(report: report, from: analysis)
        let second = builder.build(report: report, from: analysis)

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.applications, [])
        XCTAssertEqual(first.largestRecoverableItems, [])
        XCTAssertEqual(first.analytics.coverage.percentage, 0)
        XCTAssertEqual(first.attribution.applications, [])
    }

    private func diagnostic(path: String, posix: Int) -> ScannerDiagnostic {
        ScannerDiagnostic(
            path: path,
            api: .contentsOfDirectory,
            reason: "Operation not permitted",
            cocoaErrorCode: 257,
            posixErrorCode: posix
        )
    }
}
