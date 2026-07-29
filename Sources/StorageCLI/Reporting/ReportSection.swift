import StorageCore

/// Stable section identifiers and ordering used by every report renderer.
public enum ReportSection: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Report title, generation time, and scanned path.
    case metadata

    /// Logical, recoverable, volume, and node totals.
    case storageSummary = "storage-summary"

    /// Overall deterministic health, score, and warnings.
    case healthSummary = "health-summary"

    /// Existing structured recommendation counts.
    case recommendationSummary = "recommendation-summary"

    /// Existing declared risk counts.
    case riskSummary = "risk-summary"

    /// Optional cleanup-plan totals.
    case cleanupSummary = "cleanup-summary"

    /// Classification coverage and confidence counts.
    case analysisStatistics = "analysis-statistics"

    /// Per-node analysis rows.
    case analyzedNodes = "analyzed-nodes"
}

/// Existing deterministic health values represented in a report.
public struct ReportHealthSummary: Codable, Equatable, Hashable, Sendable {
    /// The final Doctor health classification.
    public let status: DoctorHealthStatus

    /// The complete version-one Doctor score calculation.
    public let score: DoctorHealthScoreOutput

    /// Existing aggregate Doctor warnings in their documented order.
    public let warnings: [DoctorWarningOutput]

    /// Creates an immutable report health summary.
    public init(
        status: DoctorHealthStatus,
        score: DoctorHealthScoreOutput,
        warnings: [DoctorWarningOutput]
    ) {
        self.status = status
        self.score = score
        self.warnings = warnings
    }
}

/// Aggregate values copied from an optional immutable cleanup plan.
public struct ReportCleanupSummary: Codable, Equatable, Hashable, Sendable {
    /// Number of nonoverlapping cleanup items in the source plan.
    public let itemCount: UInt64

    /// Estimated recoverable bytes declared by the source plan.
    public let estimatedRecoverableBytes: UInt64

    /// Whether the source plan is a nonexecuting dry run.
    public let isDryRun: Bool

    /// Creates an immutable cleanup summary.
    public init(
        itemCount: UInt64,
        estimatedRecoverableBytes: UInt64,
        isDryRun: Bool
    ) {
        self.itemCount = itemCount
        self.estimatedRecoverableBytes = estimatedRecoverableBytes
        self.isDryRun = isDryRun
    }
}

/// Aggregate classification counts derived by the existing Doctor projection.
public struct ReportAnalysisStatistics: Codable, Equatable, Hashable, Sendable {
    /// Total files and folders represented by the source scan.
    public let totalNodes: UInt64

    /// Nodes carrying existing deterministic intelligence.
    public let analyzedNodes: UInt64

    /// Nodes without deterministic ownership.
    public let unknownNodes: UInt64

    /// Existing confidence-band counts from the Doctor projection.
    public let confidence: DoctorConfidenceSummaryOutput

    /// Creates immutable report analysis statistics.
    public init(
        totalNodes: UInt64,
        analyzedNodes: UInt64,
        unknownNodes: UInt64,
        confidence: DoctorConfidenceSummaryOutput
    ) {
        self.totalNodes = totalNodes
        self.analyzedNodes = analyzedNodes
        self.unknownNodes = unknownNodes
        self.confidence = confidence
    }
}

/// Stable recommendation values used by report rows.
public enum ReportRecommendation: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Existing guidance to retain content.
    case keep

    /// Existing rule metadata declares cleanup safe.
    case safeToClean = "safe-to-clean"

    /// Existing intelligence requires review or manual verification.
    case requiresReview = "requires-review"

    /// Existing intelligence identifies system-managed content.
    case systemManaged = "system-managed"
}

/// Stable deletion-safety declarations used by report rows.
public enum ReportDeletionSafety: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Existing rule metadata explicitly declares deletion safe.
    case safeToDelete = "safe-to-delete"

    /// Existing rule metadata does not declare deletion safe.
    case notDeclaredSafe = "not-declared-safe"
}

/// One immutable analyzed-node row shared by JSON, CSV, and verbose Markdown.
public struct ReportAnalysisRow: Codable, Equatable, Hashable, Sendable {
    /// Full matched path from existing intelligence.
    public let path: String

    /// Existing application classification.
    public let application: String

    /// Existing storage category.
    public let category: RuleCategory

    /// Existing declared owner.
    public let ownership: String

    /// Existing recommendation outcomes in Intelligence Engine order.
    public let recommendations: [ReportRecommendation]

    /// Existing declared risk.
    public let risk: RiskLevel

    /// Existing rule-authored confidence.
    public let confidence: Double

    /// Existing deterministic recoverable-space estimate.
    public let recoverableBytes: UInt64

    /// Existing rule-authored deletion-safety declaration.
    public let deletionSafety: ReportDeletionSafety

    /// Creates an immutable analyzed-node report row.
    public init(
        path: String,
        application: String,
        category: RuleCategory,
        ownership: String,
        recommendations: [ReportRecommendation],
        risk: RiskLevel,
        confidence: Double,
        recoverableBytes: UInt64,
        deletionSafety: ReportDeletionSafety
    ) {
        self.path = path
        self.application = application
        self.category = category
        self.ownership = ownership
        self.recommendations = recommendations
        self.risk = risk
        self.confidence = confidence
        self.recoverableBytes = recoverableBytes
        self.deletionSafety = deletionSafety
    }
}
