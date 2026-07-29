import Foundation
import StorageCore

/// Builds one immutable report from existing analysis and optional cleanup data.
public struct ReportBuilder: Sendable {
    /// Creates a stateless report builder.
    public init() {}

    /// Projects existing immutable models into one renderer-independent document.
    ///
    /// This method reuses Doctor's aggregate projection and never scans, matches rules, generates
    /// intelligence, or executes cleanup.
    public func build(
        from analysis: StorageAnalysis,
        cleanupPlan: CleanupPlan? = nil,
        title: String = "Owly Storage Report",
        generatedAt: Date
    ) -> ReportDocument {
        let doctor = DoctorOutputBuilder().build(
            from: analysis,
            analysisDuration: 0
        )

        return ReportDocument(
            metadata: ReportMetadata(
                title: title,
                generatedAt: generatedAt,
                scannedPath: analysis.scanResult.root.path
            ),
            sections: sections(hasCleanup: cleanupPlan != nil),
            storage: doctor.storage,
            health: ReportHealthSummary(
                status: doctor.overallHealth,
                score: doctor.healthScore,
                warnings: doctor.warnings
            ),
            recommendations: doctor.recommendations,
            risks: doctor.risks,
            cleanup: cleanupPlan.map(cleanupSummary),
            statistics: statistics(from: doctor),
            analyses: rows(from: analysis.intelligenceResult.analyses)
        )
    }

    private func sections(hasCleanup: Bool) -> [ReportSection] {
        var values: [ReportSection] = [
            .metadata,
            .storageSummary,
            .healthSummary,
            .recommendationSummary,
            .riskSummary,
        ]
        if hasCleanup {
            values.append(.cleanupSummary)
        }
        values.append(.analysisStatistics)
        values.append(.analyzedNodes)
        return values
    }

    private func cleanupSummary(_ plan: CleanupPlan) -> ReportCleanupSummary {
        ReportCleanupSummary(
            itemCount: UInt64(plan.items.count),
            estimatedRecoverableBytes: plan.estimatedRecoverableBytes,
            isDryRun: plan.isDryRun
        )
    }

    private func statistics(
        from doctor: DoctorCommandOutput
    ) -> ReportAnalysisStatistics {
        ReportAnalysisStatistics(
            totalNodes: addingWithoutOverflow(
                doctor.storage.fileCount,
                doctor.storage.folderCount
            ),
            analyzedNodes: doctor.storage.analyzedNodes,
            unknownNodes: doctor.storage.unknownNodes,
            confidence: doctor.confidence
        )
    }

    private func rows(
        from analyses: [IntelligenceAnalysis]
    ) -> [ReportAnalysisRow] {
        analyses.sorted(by: analysisOrder).map { analysis in
            ReportAnalysisRow(
                path: analysis.matchedPath,
                application: analysis.ownership.application,
                category: analysis.category,
                ownership: analysis.ownership.owner,
                recommendations: analysis.recommendations.map {
                    recommendation($0.kind)
                },
                risk: analysis.riskLevel,
                confidence: analysis.confidence,
                recoverableBytes: analysis.estimatedRecoverableBytes,
                deletionSafety:
                    analysis.safeToDelete
                    ? .safeToDelete
                    : .notDeclaredSafe
            )
        }
    }

    private func analysisOrder(
        _ first: IntelligenceAnalysis,
        _ second: IntelligenceAnalysis
    ) -> Bool {
        if first.matchedPath != second.matchedPath {
            return first.matchedPath < second.matchedPath
        }
        return first.nodeIdentifier < second.nodeIdentifier
    }

    private func recommendation(
        _ kind: IntelligenceRecommendation.Kind
    ) -> ReportRecommendation {
        switch kind {
        case .keep:
            .keep
        case .review, .requiresManualVerification:
            .requiresReview
        case .safeToClean:
            .safeToClean
        case .systemManaged:
            .systemManaged
        }
    }

    private func addingWithoutOverflow(
        _ first: UInt64,
        _ second: UInt64
    ) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}
