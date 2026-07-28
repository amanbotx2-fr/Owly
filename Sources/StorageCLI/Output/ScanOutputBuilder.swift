import Foundation
import StorageCore

struct ScanOutputBuilder: Sendable {
    func build(
        from analysis: StorageAnalysis,
        analysisDuration: TimeInterval
    ) -> ScanCommandOutput {
        let scan = analysis.scanResult
        let intelligence = analysis.intelligenceResult
        let summary = scan.summary

        return ScanCommandOutput(
            path: scan.root.path,
            durations: ScanDurationOutput(
                analysisSeconds: max(0, analysisDuration),
                scanSeconds: max(0, scan.durationInSeconds)
            ),
            storage: ScanStorageOutput(
                logicalBytes: summary.scannedSizeInBytes,
                recoverableBytes: recoverableBytes(in: intelligence),
                volumeCapacityBytes: summary.totalCapacityInBytes,
                volumeUsedBytes: summary.usedCapacityInBytes,
                volumeFreeBytes: summary.freeCapacityInBytes
            ),
            nodes: ScanNodeOutput(
                total: addingWithoutOverflow(summary.fileCount, summary.folderCount),
                files: summary.fileCount,
                folders: summary.folderCount,
                analyzed: UInt64(intelligence.analyses.count),
                unexplained: UInt64(intelligence.unexplainedPaths.count)
            ),
            recommendations: recommendationSummary(in: intelligence),
            highestRisk: highestRisk(in: intelligence)
        )
    }

    private func recoverableBytes(in intelligence: IntelligenceResult) -> UInt64 {
        intelligence.analyses.reduce(0) {
            addingWithoutOverflow($0, $1.estimatedRecoverableBytes)
        }
    }

    private func recommendationSummary(
        in intelligence: IntelligenceResult
    ) -> ScanRecommendationOutput {
        var counts: [IntelligenceRecommendation.Kind: UInt64] = [:]
        var total: UInt64 = 0

        for analysis in intelligence.analyses {
            for recommendation in analysis.recommendations {
                counts[recommendation.kind] = addingWithoutOverflow(
                    counts[recommendation.kind, default: 0],
                    1
                )
                total = addingWithoutOverflow(total, 1)
            }
        }

        return ScanRecommendationOutput(
            total: total,
            keep: counts[.keep, default: 0],
            review: counts[.review, default: 0],
            safeToClean: counts[.safeToClean, default: 0],
            requiresManualVerification: counts[.requiresManualVerification, default: 0],
            systemManaged: counts[.systemManaged, default: 0]
        )
    }

    private func highestRisk(in intelligence: IntelligenceResult) -> ScanRiskOutput {
        var highestRisk = ScanRiskOutput.none

        for analysis in intelligence.analyses {
            switch analysis.riskLevel {
            case .critical:
                return .critical
            case .review:
                highestRisk = .review
            case .safe where highestRisk == .none:
                highestRisk = .safe
            case .safe:
                break
            }
        }
        return highestRisk
    }

    private func addingWithoutOverflow(_ first: UInt64, _ second: UInt64) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}
