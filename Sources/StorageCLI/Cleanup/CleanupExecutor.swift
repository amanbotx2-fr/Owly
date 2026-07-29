import StorageCore

/// Revalidates and executes an explicitly authorized cleanup plan item by item.
struct CleanupExecutor: Sendable {
    private let fileSystem: any CleanupFileSystem
    private let planner: CleanupPlanner

    init(
        fileSystem: any CleanupFileSystem,
        planner: CleanupPlanner = CleanupPlanner()
    ) {
        self.fileSystem = fileSystem
        self.planner = planner
    }

    func execute(
        plan: CleanupPlan,
        refreshedAnalysis: StorageAnalysis
    ) async -> CleanExecutionOutput {
        let refreshedPlan = planner.plan(
            from: refreshedAnalysis,
            isDryRun: false
        )
        let refreshedItems = itemIndex(refreshedPlan.items)
        var deleted: [CleanDeletedItemOutput] = []
        var skipped: [CleanSkippedItemOutput] = []
        var failed: [CleanFailedItemOutput] = []

        for item in plan.items {
            switch await execute(item, refreshedItems: refreshedItems) {
            case .deleted(let output):
                deleted.append(output)
            case .skipped(let output):
                skipped.append(output)
            case .failed(let output):
                failed.append(output)
            }
        }

        return CleanExecutionOutput(
            recoveredBytes: deleted.reduce(into: 0) { total, item in
                total = addingWithoutOverflow(total, item.recoveredBytes)
            },
            deletedItems: deleted,
            skippedItems: skipped,
            failedItems: failed
        )
    }

    private func execute(
        _ item: CleanupPlan.Item,
        refreshedItems: [String: CleanupPlan.Item]
    ) async -> CleanupItemExecution {
        guard await fileSystem.itemExists(atPath: item.path) else {
            return .skipped(
                CleanSkippedItemOutput(
                    path: item.path,
                    reason: .noLongerExists
                )
            )
        }
        guard let refreshedItem = refreshedItems[item.path] else {
            return .skipped(
                CleanSkippedItemOutput(
                    path: item.path,
                    reason: .noLongerQualifies
                )
            )
        }

        do {
            try await fileSystem.removeItem(atPath: item.path)
            return .deleted(
                CleanDeletedItemOutput(
                    path: item.path,
                    recoveredBytes: refreshedItem.estimatedRecoverableBytes
                )
            )
        } catch {
            return .failed(
                CleanFailedItemOutput(
                    path: item.path,
                    reason: .deletionFailed
                )
            )
        }
    }

    private func itemIndex(
        _ items: [CleanupPlan.Item]
    ) -> [String: CleanupPlan.Item] {
        var index: [String: CleanupPlan.Item] = [:]
        index.reserveCapacity(items.count)
        for item in items where index[item.path] == nil {
            index[item.path] = item
        }
        return index
    }

    private func addingWithoutOverflow(
        _ first: UInt64,
        _ second: UInt64
    ) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}

private enum CleanupItemExecution {
    case deleted(CleanDeletedItemOutput)
    case skipped(CleanSkippedItemOutput)
    case failed(CleanFailedItemOutput)
}
