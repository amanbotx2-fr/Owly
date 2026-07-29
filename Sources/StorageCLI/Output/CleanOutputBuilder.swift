import StorageCore

/// Converts an immutable cleanup plan and optional execution into versioned output.
struct CleanOutputBuilder: Sendable {
    func build(
        mode: CleanMode,
        analysis: StorageAnalysis,
        recommendation: CleanRecommendationSelection,
        plan: CleanupPlan,
        execution: CleanExecutionOutput?
    ) -> CleanCommandOutput {
        CleanCommandOutput(
            mode: mode,
            path: analysis.scanResult.root.path,
            recommendation: recommendation,
            plan: CleanPlanOutput(
                estimatedRecoverableBytes: plan.estimatedRecoverableBytes,
                items: plan.items.map(plannedItem)
            ),
            execution: execution
        )
    }

    private func plannedItem(
        _ item: CleanupPlan.Item
    ) -> CleanPlannedItemOutput {
        CleanPlannedItemOutput(
            path: item.path,
            reason: item.reason,
            risk: item.riskLevel,
            estimatedRecoverableBytes: item.estimatedRecoverableBytes
        )
    }
}
