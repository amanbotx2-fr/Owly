import Foundation

@testable import StorageCLI
@testable import StorageCore

enum ReportTestFixtures {
    static let generatedAt = Date(timeIntervalSince1970: 1_940_000_000)

    static func analysis(
        scanResult: ScanResult = CleanCommandFixtures.scanResult(),
        rules: [Rule] = CleanCommandFixtures.rules()
    ) throws -> StorageAnalysis {
        try CleanCommandFixtures.analysis(
            scanResult: scanResult,
            rules: rules
        )
    }

    static func document(
        includesCleanup: Bool = true
    ) throws -> ReportDocument {
        let analysis = try analysis()
        let plan =
            includesCleanup
            ? CleanupPlanner().plan(from: analysis, isDryRun: true)
            : nil
        return ReportBuilder().build(
            from: analysis,
            cleanupPlan: plan,
            generatedAt: generatedAt
        )
    }

    static func minimalDocument(
        analyses: [ReportAnalysisRow] = []
    ) -> ReportDocument {
        ReportDocument(
            metadata: ReportMetadata(
                title: "Owly Storage Report",
                generatedAt: Date(timeIntervalSince1970: 0),
                scannedPath: "/empty"
            ),
            sections: emptySections(),
            storage: emptyStorage(),
            health: ReportHealthSummary(
                status: .healthy,
                score: DoctorHealthScoreOutput(
                    base: 100,
                    value: 100,
                    penalties: zeroPenalties()
                ),
                warnings: []
            ),
            recommendations: DoctorRecommendationSummaryOutput(
                total: 0,
                safeToClean: 0,
                requiresReview: 0,
                keep: 0,
                systemManaged: 0
            ),
            risks: DoctorRiskSummaryOutput(
                total: 0,
                critical: 0,
                review: 0,
                safe: 0
            ),
            cleanup: nil,
            statistics: ReportAnalysisStatistics(
                totalNodes: 1,
                analyzedNodes: 0,
                unknownNodes: 1,
                confidence: DoctorConfidenceSummaryOutput(
                    total: 0,
                    high: 0,
                    medium: 0,
                    low: 0,
                    lowPercent: 0
                )
            ),
            analyses: analyses
        )
    }

    private static func emptyStorage() -> DoctorStorageOutput {
        DoctorStorageOutput(
            logicalBytes: 0,
            recoverableBytes: 0,
            recoverablePercent: 0,
            fileCount: 0,
            folderCount: 1,
            analyzedNodes: 0,
            unknownNodes: 1,
            unknownPercent: 100,
            volumeCapacityBytes: 0,
            volumeUsedBytes: 0,
            volumeFreeBytes: 0,
            volumeUsedPercent: nil
        )
    }

    private static func emptySections() -> [ReportSection] {
        [
            .metadata,
            .storageSummary,
            .healthSummary,
            .recommendationSummary,
            .riskSummary,
            .analysisStatistics,
            .analyzedNodes,
        ]
    }

    static func escapedRow() -> ReportAnalysisRow {
        ReportAnalysisRow(
            path: "/tmp/a,b",
            application: #"App, "Suite""#,
            category: .cache,
            ownership: "Owner\nTeam",
            recommendations: [.safeToClean],
            risk: .safe,
            confidence: 0.95,
            recoverableBytes: 42,
            deletionSafety: .safeToDelete
        )
    }

    private static func zeroPenalties() -> DoctorHealthPenaltyOutput {
        DoctorHealthPenaltyOutput(
            criticalRisk: 0,
            reviewRequired: 0,
            unknownOwnership: 0,
            lowConfidence: 0,
            recoverableStorage: 0,
            diskFullness: 0
        )
    }
}

actor ReportFileWriterStub: ReportFileWriter {
    struct Write: Equatable, Sendable {
        let report: String
        let url: URL
    }

    private let failure: ReportError?
    private var recordedWrites: [Write] = []

    init(failure: ReportError? = nil) {
        self.failure = failure
    }

    func write(_ report: String, to url: URL) async throws {
        if let failure {
            throw failure
        }
        recordedWrites.append(
            Write(
                report: report,
                url: url
            )
        )
    }

    func writes() -> [Write] {
        recordedWrites
    }
}

actor ReportOpenerStub: ReportOpener {
    private let result: Bool
    private var openedURLs: [URL] = []

    init(result: Bool = true) {
        self.result = result
    }

    func openReport(at url: URL) async -> Bool {
        openedURLs.append(url)
        return result
    }

    func urls() -> [URL] {
        openedURLs
    }
}

func makeReportCLI(
    scanner: SequentialCleanScannerStub,
    reportFileWriter: any ReportFileWriter = ReportFileWriterStub(),
    reportOpener: any ReportOpener = ReportOpenerStub()
) -> OwlyCLI {
    OwlyCLI(
        context: CLIContext(
            configuration: CLIConfiguration(),
            engine: makeCleanEngine(scanner: scanner),
            currentDirectory: URL(
                fileURLWithPath: CleanCommandFixtures.rootPath,
                isDirectory: true
            ),
            currentDate: { ReportTestFixtures.generatedAt },
            reportFileWriter: reportFileWriter,
            reportOpener: reportOpener
        )
    )
}
