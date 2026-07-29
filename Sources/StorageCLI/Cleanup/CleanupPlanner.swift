import Foundation
import StorageCore

/// Produces conservative immutable cleanup plans from existing storage intelligence.
struct CleanupPlanner: Sendable {
    func plan(
        from analysis: StorageAnalysis,
        isDryRun: Bool
    ) -> CleanupPlan {
        let eligibleAnalyses = eligibleAnalysisIndex(
            analysis.intelligenceResult.analyses
        )
        var items: [CleanupPlan.Item] = []
        var pendingNodes = [analysis.scanResult.root]

        while let node = pendingNodes.popLast() {
            if let eligible = eligibleAnalyses[node.id] {
                items.append(item(from: eligible))
                continue
            }
            pendingNodes.append(contentsOf: node.children.reversed())
        }

        items.sort {
            if $0.path != $1.path {
                return $0.path < $1.path
            }
            return $0.id.uuidString < $1.id.uuidString
        }

        return CleanupPlan(
            id: analysis.intelligenceResult.id,
            createdAt: analysis.intelligenceResult.generatedAt,
            items: items,
            estimatedRecoverableBytes: items.reduce(into: 0) { total, item in
                total = addingWithoutOverflow(
                    total,
                    item.estimatedRecoverableBytes
                )
            },
            isDryRun: isDryRun
        )
    }

    private func eligibleAnalysisIndex(
        _ analyses: [IntelligenceAnalysis]
    ) -> [String: EligibleCleanupAnalysis] {
        var index: [String: EligibleCleanupAnalysis] = [:]
        index.reserveCapacity(analyses.count)

        for analysis in analyses {
            guard
                index[analysis.nodeIdentifier] == nil,
                let recommendation = eligibleRecommendation(in: analysis)
            else {
                continue
            }
            index[analysis.nodeIdentifier] = EligibleCleanupAnalysis(
                analysis: analysis,
                recommendation: recommendation
            )
        }
        return index
    }

    private func eligibleRecommendation(
        in analysis: IntelligenceAnalysis
    ) -> IntelligenceRecommendation? {
        let recommendationKinds = Set(analysis.recommendations.map(\.kind))
        let containsUnsafeOutcome =
            recommendationKinds.contains(.keep)
            || recommendationKinds.contains(.review)
            || recommendationKinds.contains(.requiresManualVerification)
            || recommendationKinds.contains(.systemManaged)

        guard
            recommendationKinds.contains(.safeToClean),
            !containsUnsafeOutcome,
            analysis.safeToDelete,
            analysis.riskLevel == .safe,
            analysis.category != .system,
            !analysis.ownership.owner.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty
        else {
            return nil
        }

        return analysis.recommendations.first {
            $0.kind == .safeToClean
        }
    }

    private func item(
        from eligible: EligibleCleanupAnalysis
    ) -> CleanupPlan.Item {
        CleanupPlan.Item(
            id: eligible.recommendation.id,
            path: eligible.analysis.matchedPath,
            reason: eligible.recommendation.details,
            riskLevel: eligible.analysis.riskLevel,
            estimatedRecoverableBytes: eligible.analysis.estimatedRecoverableBytes
        )
    }

    private func addingWithoutOverflow(
        _ first: UInt64,
        _ second: UInt64
    ) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}

private struct EligibleCleanupAnalysis {
    let analysis: IntelligenceAnalysis
    let recommendation: IntelligenceRecommendation
}
