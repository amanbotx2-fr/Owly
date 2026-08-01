import Foundation

@testable import StorageCLI
@testable import StorageCore

extension ReportTestFixtures {
    static func htmlDocument(
        analysis: StorageAnalysis? = nil
    ) throws -> HTMLReportDocument {
        let analysis = try analysis ?? self.analysis()
        let report = ReportBuilder().build(
            from: analysis,
            cleanupPlan: CleanupPlanner().plan(from: analysis, isDryRun: true),
            generatedAt: generatedAt
        )
        return HTMLReportBuilder().build(
            report: report,
            from: analysis,
            ruleRuntimeReport: runtimeReport()
        )
    }

    static func runtimeReport() -> RuleRuntimeReport {
        RuleRuntimeReport(
            builtInRuleCount: 159,
            customRuleCount: 3,
            overrideCount: 2,
            disabledCount: 1,
            loadedFiles: ["company.yaml"],
            diagnostics: [],
            customRuleDirectory: "/rules",
            packReport: PackRuntimeReport(
                packsDirectory: "/packs",
                currentOwlyVersion: OwlyCore.version,
                packs: []
            )
        )
    }

    static func largeHTMLDocument(applicationCount: Int) -> HTMLReportDocument {
        let applications = makeApplications(applicationCount)
        let base = minimalDocument()
        let analytics = makeAnalytics(applications)
        let attribution = ApplicationAttributionReport(
            rootPath: base.metadata.scannedPath,
            totalBytes: applications.reduce(0) { $0 + $1.totalBytes },
            unattributedBytes: 0,
            unattributedNodes: 0,
            applications: applications
        )
        return HTMLReportDocument(
            report: base,
            scanCompletedAt: generatedAt,
            owlyVersion: OwlyCore.version,
            analytics: analytics,
            attribution: attribution,
            applications: applications.map {
                HTMLApplicationReport(attribution: $0, explanations: [])
            },
            largestRecoverableItems: [],
            warnings: [],
            ruleSources: HTMLRuleSourceSummary(
                builtInRules: 159,
                rulePacks: 0,
                packRules: 0,
                customRules: 0,
                overrides: 0,
                disabled: 0
            )
        )
    }

    private static func makeApplications(
        _ applicationCount: Int
    ) -> [ApplicationAttribution] {
        (0..<applicationCount).map { index in
            let bytes = UInt64(applicationCount - index) * 1_024
            return ApplicationAttribution(
                id: "application-\(index)",
                name: "Application \(String(format: "%03d", index))",
                totalBytes: bytes,
                recoverableBytes: UInt64(index) * 128,
                safeBytes: bytes,
                reviewBytes: 0,
                keepBytes: 0,
                unknownBytes: 0,
                matchedRules: ["rule-\(index)"],
                matchedNodes: 1,
                unknownNodes: 0,
                storageCategories: [
                    StorageCategoryAttribution(
                        category: .cache,
                        name: "Cache",
                        logicalBytes: bytes,
                        matchedNodes: 1
                    )
                ],
                coveragePercentage: 100
            )
        }
    }

    private static func makeAnalytics(
        _ applications: [ApplicationAttribution]
    ) -> StorageAnalytics {
        StorageAnalytics(
            detectedApplications: applications.map(\.name),
            largestApplications: applications.prefix(10).map {
                ApplicationStatistics(
                    application: $0.name,
                    recognizedNodes: $0.matchedNodes,
                    logicalBytes: $0.totalBytes
                )
            },
            rules: RuleStatistics(
                matchedRuleCount: UInt64(applications.count),
                totalMatchCount: UInt64(applications.count),
                mostCommonRules: []
            ),
            coverage: CoverageStatistics(
                recognizedNodes: UInt64(applications.count),
                unknownNodes: 0,
                percentage: applications.isEmpty ? 0 : 100
            ),
            recommendations: RecommendationStatistics(
                safeBytes: applications.reduce(0) { $0 + $1.safeBytes },
                reviewBytes: 0,
                keepBytes: 0,
                unknownBytes: 0
            ),
            ruleRuntimeReport: nil
        )
    }
}
