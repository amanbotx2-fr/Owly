import Foundation
import StorageCore

/// Converts an existing StorageAnalysis into one aggregate, path-free Doctor report.
struct DoctorOutputBuilder: Sendable {
    private let healthScorer = DoctorHealthScorer()

    func build(
        from analysis: StorageAnalysis,
        analysisDuration: TimeInterval
    ) -> DoctorCommandOutput {
        let scan = analysis.scanResult
        let intelligence = analysis.intelligenceResult
        let summary = scan.summary
        let aggregation = aggregate(intelligence.analyses)
        let storage = makeStorage(
            summary: summary,
            intelligence: intelligence,
            recoverableBytes: aggregation.recoverableBytes
        )
        let risks = aggregation.riskSummary
        let recommendations = aggregation.recommendationSummary
        let confidence = aggregation.confidenceSummary
        let assessment = healthScorer.assess(
            storage: storage,
            risks: risks,
            recommendations: recommendations,
            confidence: confidence
        )

        return DoctorCommandOutput(
            path: scan.root.path,
            overallHealth: assessment.status,
            healthScore: assessment.score,
            durations: DoctorDurationOutput(
                analysisSeconds: max(0, analysisDuration),
                scanSeconds: max(0, scan.durationInSeconds)
            ),
            storage: storage,
            risks: risks,
            recommendations: recommendations,
            confidence: confidence,
            warnings: warnings(
                storage: storage,
                risks: risks,
                confidence: confidence
            )
        )
    }

    private func aggregate(_ analyses: [IntelligenceAnalysis]) -> Aggregation {
        var aggregation = Aggregation()
        for analysis in analyses {
            aggregation.consume(analysis)
        }
        return aggregation
    }

    private func makeStorage(
        summary: StorageSummary,
        intelligence: IntelligenceResult,
        recoverableBytes: UInt64
    ) -> DoctorStorageOutput {
        let totalNodes = addingWithoutOverflow(summary.fileCount, summary.folderCount)
        let unknownNodes = UInt64(intelligence.unexplainedPaths.count)

        return DoctorStorageOutput(
            logicalBytes: summary.scannedSizeInBytes,
            recoverableBytes: recoverableBytes,
            recoverablePercent: percentage(recoverableBytes, of: summary.scannedSizeInBytes),
            fileCount: summary.fileCount,
            folderCount: summary.folderCount,
            analyzedNodes: UInt64(intelligence.analyses.count),
            unknownNodes: unknownNodes,
            unknownPercent: percentage(unknownNodes, of: totalNodes),
            volumeCapacityBytes: summary.totalCapacityInBytes,
            volumeUsedBytes: summary.usedCapacityInBytes,
            volumeFreeBytes: summary.freeCapacityInBytes,
            volumeUsedPercent: percentageIfAvailable(
                summary.usedCapacityInBytes,
                of: summary.totalCapacityInBytes
            )
        )
    }

    private func warnings(
        storage: DoctorStorageOutput,
        risks: DoctorRiskSummaryOutput,
        confidence: DoctorConfidenceSummaryOutput
    ) -> [DoctorWarningOutput] {
        [
            criticalRiskWarning(risks),
            diskFullnessWarning(storage),
            unknownOwnershipWarning(storage),
            lowConfidenceWarning(confidence),
            recoverableStorageWarning(storage),
            noMatchingRulesWarning(storage),
        ].compactMap { $0 }
    }

    private func criticalRiskWarning(
        _ risks: DoctorRiskSummaryOutput
    ) -> DoctorWarningOutput? {
        guard risks.critical > 0 else {
            return nil
        }
        return DoctorWarningOutput(
            code: .criticalRisk,
            message: countMessage(
                risks.critical,
                singular: "classification carries critical risk.",
                plural: "classifications carry critical risk."
            )
        )
    }

    private func diskFullnessWarning(
        _ storage: DoctorStorageOutput
    ) -> DoctorWarningOutput? {
        guard let volumeUsedPercent = storage.volumeUsedPercent, volumeUsedPercent >= 90 else {
            return nil
        }
        return DoctorWarningOutput(
            code: .diskNearlyFull,
            message:
                "The scanned volume is "
                + "\(CLIValueFormatter.percent(volumeUsedPercent)) full."
        )
    }

    private func unknownOwnershipWarning(
        _ storage: DoctorStorageOutput
    ) -> DoctorWarningOutput? {
        guard storage.unknownNodes > 0 else {
            return nil
        }
        return DoctorWarningOutput(
            code: .unknownOwnership,
            message: countMessage(
                storage.unknownNodes,
                singular: "node has unknown ownership.",
                plural: "nodes have unknown ownership."
            )
        )
    }

    private func lowConfidenceWarning(
        _ confidence: DoctorConfidenceSummaryOutput
    ) -> DoctorWarningOutput? {
        guard confidence.low > 0 else {
            return nil
        }
        return DoctorWarningOutput(
            code: .lowConfidence,
            message: countMessage(
                confidence.low,
                singular: "classification has low confidence.",
                plural: "classifications have low confidence."
            )
        )
    }

    private func recoverableStorageWarning(
        _ storage: DoctorStorageOutput
    ) -> DoctorWarningOutput? {
        guard storage.recoverableBytes > 0, storage.recoverablePercent >= 25 else {
            return nil
        }
        return DoctorWarningOutput(
            code: .largeRecoverableOpportunity,
            message:
                "\(CLIValueFormatter.percent(storage.recoverablePercent)) "
                + "of scanned logical storage is recoverable."
        )
    }

    private func noMatchingRulesWarning(
        _ storage: DoctorStorageOutput
    ) -> DoctorWarningOutput? {
        guard
            storage.analyzedNodes == 0,
            storage.fileCount > 0 || storage.folderCount > 0
        else {
            return nil
        }
        return DoctorWarningOutput(
            code: .noMatchingRules,
            message: "No matching rules classified nodes in this scan."
        )
    }

    private func percentage(_ numerator: UInt64, of denominator: UInt64) -> Double {
        guard denominator > 0 else {
            return 0
        }
        let ratio = min(1, Double(numerator) / Double(denominator))
        return roundedPercent(ratio * 100)
    }

    private func percentageIfAvailable(
        _ numerator: UInt64,
        of denominator: UInt64
    ) -> Double? {
        guard denominator > 0 else {
            return nil
        }
        return percentage(numerator, of: denominator)
    }

    private func roundedPercent(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }

    private func countMessage(
        _ count: UInt64,
        singular: String,
        plural: String
    ) -> String {
        "\(count) \(count == 1 ? singular : plural)"
    }

    private func addingWithoutOverflow(_ first: UInt64, _ second: UInt64) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}

private struct Aggregation {
    private(set) var recoverableBytes: UInt64 = 0
    private(set) var criticalRisk: UInt64 = 0
    private(set) var reviewRisk: UInt64 = 0
    private(set) var safeRisk: UInt64 = 0
    private(set) var safeToClean: UInt64 = 0
    private(set) var requiresReview: UInt64 = 0
    private(set) var keep: UInt64 = 0
    private(set) var systemManaged: UInt64 = 0
    private(set) var highConfidence: UInt64 = 0
    private(set) var mediumConfidence: UInt64 = 0
    private(set) var lowConfidence: UInt64 = 0

    var riskSummary: DoctorRiskSummaryOutput {
        DoctorRiskSummaryOutput(
            total: addingWithoutOverflow(
                criticalRisk,
                addingWithoutOverflow(reviewRisk, safeRisk)
            ),
            critical: criticalRisk,
            review: reviewRisk,
            safe: safeRisk
        )
    }

    var recommendationSummary: DoctorRecommendationSummaryOutput {
        DoctorRecommendationSummaryOutput(
            total: addingWithoutOverflow(
                safeToClean,
                addingWithoutOverflow(
                    requiresReview,
                    addingWithoutOverflow(keep, systemManaged)
                )
            ),
            safeToClean: safeToClean,
            requiresReview: requiresReview,
            keep: keep,
            systemManaged: systemManaged
        )
    }

    var confidenceSummary: DoctorConfidenceSummaryOutput {
        let total = addingWithoutOverflow(
            highConfidence,
            addingWithoutOverflow(mediumConfidence, lowConfidence)
        )
        return DoctorConfidenceSummaryOutput(
            total: total,
            high: highConfidence,
            medium: mediumConfidence,
            low: lowConfidence,
            lowPercent: percentage(lowConfidence, of: total)
        )
    }

    mutating func consume(_ analysis: IntelligenceAnalysis) {
        recoverableBytes = addingWithoutOverflow(
            recoverableBytes,
            analysis.estimatedRecoverableBytes
        )

        switch analysis.riskLevel {
        case .critical:
            criticalRisk = incrementingWithoutOverflow(criticalRisk)
        case .review:
            reviewRisk = incrementingWithoutOverflow(reviewRisk)
        case .safe:
            safeRisk = incrementingWithoutOverflow(safeRisk)
        }

        if analysis.confidence < 0.75 {
            lowConfidence = incrementingWithoutOverflow(lowConfidence)
        } else if analysis.confidence < 0.9 {
            mediumConfidence = incrementingWithoutOverflow(mediumConfidence)
        } else {
            highConfidence = incrementingWithoutOverflow(highConfidence)
        }

        for recommendation in analysis.recommendations {
            consume(recommendation.kind)
        }
    }

    private mutating func consume(_ kind: IntelligenceRecommendation.Kind) {
        switch kind {
        case .keep:
            keep = incrementingWithoutOverflow(keep)
        case .review, .requiresManualVerification:
            requiresReview = incrementingWithoutOverflow(requiresReview)
        case .safeToClean:
            safeToClean = incrementingWithoutOverflow(safeToClean)
        case .systemManaged:
            systemManaged = incrementingWithoutOverflow(systemManaged)
        }
    }

    private func percentage(_ numerator: UInt64, of denominator: UInt64) -> Double {
        guard denominator > 0 else {
            return 0
        }
        let ratio = min(1, Double(numerator) / Double(denominator))
        return (ratio * 10_000).rounded() / 100
    }

    private func incrementingWithoutOverflow(_ value: UInt64) -> UInt64 {
        addingWithoutOverflow(value, 1)
    }

    private func addingWithoutOverflow(_ first: UInt64, _ second: UInt64) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}
