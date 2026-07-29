import StorageCore

/// Versioned machine-readable output produced by `owly clean`.
public struct CleanCommandOutput: Codable, Equatable, Hashable, Sendable {
    /// The current Clean-output schema version.
    public static let currentSchemaVersion = 1

    /// The schema version used by this payload.
    public let schemaVersion: Int

    /// The stable command discriminator.
    public let command: String

    /// Whether this invocation planned or explicitly applied cleanup.
    public let mode: CleanMode

    /// The root path analyzed for cleanup.
    public let path: String

    /// The recommendation policy selected by the caller.
    public let recommendation: CleanRecommendationSelection

    /// The immutable plan produced from the initial analysis.
    public let plan: CleanPlanOutput

    /// Per-item execution results, present only in apply mode.
    public let execution: CleanExecutionOutput?

    /// Creates a stable version-one Clean payload.
    public init(
        mode: CleanMode,
        path: String,
        recommendation: CleanRecommendationSelection,
        plan: CleanPlanOutput,
        execution: CleanExecutionOutput?
    ) {
        schemaVersion = Self.currentSchemaVersion
        command = "clean"
        self.mode = mode
        self.path = path
        self.recommendation = recommendation
        self.plan = plan
        self.execution = execution
    }
}

/// Supported Clean execution modes.
public enum CleanMode: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Produce a plan without removing anything.
    case dryRun = "dry-run"

    /// Revalidate and explicitly apply a plan.
    case apply
}

// swift-format-ignore
/// Recommendation policies supported by Clean version one.
public enum CleanRecommendationSelection: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Plan only items carrying the existing safe-to-clean recommendation.
    case safe
}

/// A presentation-safe cleanup plan.
public struct CleanPlanOutput: Codable, Equatable, Hashable, Sendable {
    /// The number of nonoverlapping planned items.
    public let itemCount: UInt64

    /// The deterministic estimated recovery across planned items.
    public let estimatedRecoverableBytes: UInt64

    /// Planned items in deterministic path order.
    public let items: [CleanPlannedItemOutput]

    /// Creates immutable cleanup-plan output.
    public init(
        estimatedRecoverableBytes: UInt64,
        items: [CleanPlannedItemOutput]
    ) {
        itemCount = UInt64(items.count)
        self.estimatedRecoverableBytes = estimatedRecoverableBytes
        self.items = items
    }
}

/// One item selected by the conservative cleanup policy.
public struct CleanPlannedItemOutput: Codable, Equatable, Hashable, Sendable {
    /// The filesystem path proposed for deletion.
    public let path: String

    /// Existing rule-authored details supporting cleanup.
    public let reason: String

    /// Existing declared risk.
    public let risk: RiskLevel

    /// Existing deterministic recoverable-space estimate.
    public let estimatedRecoverableBytes: UInt64

    /// Creates immutable planned-item output.
    public init(
        path: String,
        reason: String,
        risk: RiskLevel,
        estimatedRecoverableBytes: UInt64
    ) {
        self.path = path
        self.reason = reason
        self.risk = risk
        self.estimatedRecoverableBytes = estimatedRecoverableBytes
    }
}

/// Aggregate and per-item results from one explicitly authorized apply operation.
public struct CleanExecutionOutput: Codable, Equatable, Hashable, Sendable {
    /// The bytes associated with successful refreshed deletions.
    public let recoveredBytes: UInt64

    /// The number of successfully deleted items.
    public let deletedCount: UInt64

    /// The number of stale items skipped safely.
    public let skippedCount: UInt64

    /// The number of items whose individual deletion failed.
    public let failedCount: UInt64

    /// Successful deletions in original plan order.
    public let deletedItems: [CleanDeletedItemOutput]

    /// Stale items in original plan order.
    public let skippedItems: [CleanSkippedItemOutput]

    /// Failed deletions in original plan order.
    public let failedItems: [CleanFailedItemOutput]

    /// Creates immutable execution output.
    public init(
        recoveredBytes: UInt64,
        deletedItems: [CleanDeletedItemOutput],
        skippedItems: [CleanSkippedItemOutput],
        failedItems: [CleanFailedItemOutput]
    ) {
        self.recoveredBytes = recoveredBytes
        deletedCount = UInt64(deletedItems.count)
        skippedCount = UInt64(skippedItems.count)
        failedCount = UInt64(failedItems.count)
        self.deletedItems = deletedItems
        self.skippedItems = skippedItems
        self.failedItems = failedItems
    }
}

/// One successfully removed cleanup item.
public struct CleanDeletedItemOutput: Codable, Equatable, Hashable, Sendable {
    /// The removed path.
    public let path: String

    /// The refreshed recoverable-byte estimate associated with the removal.
    public let recoveredBytes: UInt64

    /// Creates immutable successful-deletion output.
    public init(path: String, recoveredBytes: UInt64) {
        self.path = path
        self.recoveredBytes = recoveredBytes
    }
}

/// One stale cleanup item skipped before deletion.
public struct CleanSkippedItemOutput: Codable, Equatable, Hashable, Sendable {
    /// The path that was not removed.
    public let path: String

    /// The deterministic reason the item was skipped.
    public let reason: CleanSkipReason

    /// Creates immutable skipped-item output.
    public init(path: String, reason: CleanSkipReason) {
        self.path = path
        self.reason = reason
    }
}

/// Reasons an initially planned item can become stale.
public enum CleanSkipReason: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// The path disappeared after the initial analysis.
    case noLongerExists = "no-longer-exists"

    /// Refreshed intelligence no longer authorizes automatic cleanup.
    case noLongerQualifies = "no-longer-qualifies"
}

/// One cleanup item whose isolated deletion failed.
public struct CleanFailedItemOutput: Codable, Equatable, Hashable, Sendable {
    /// The path that could not be removed.
    public let path: String

    /// A typed public reason that never contains a raw filesystem error.
    public let reason: CleanFailureReason

    /// Creates immutable failed-item output.
    public init(path: String, reason: CleanFailureReason) {
        self.path = path
        self.reason = reason
    }
}

/// Public failure reasons supported by cleanup execution.
public enum CleanFailureReason: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// The native removal operation failed.
    case deletionFailed = "deletion-failed"
}
