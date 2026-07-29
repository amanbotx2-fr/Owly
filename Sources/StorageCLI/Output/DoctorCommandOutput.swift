import Foundation

/// Versioned machine-readable output produced by `owly doctor`.
public struct DoctorCommandOutput: Codable, Equatable, Hashable, Sendable {
    /// The current Doctor-output schema version.
    public static let currentSchemaVersion = 1

    /// The schema version used by this payload.
    public let schemaVersion: Int

    /// The stable command discriminator.
    public let command: String

    /// The standardized filesystem path that was analyzed.
    public let path: String

    /// The final deterministic storage-health classification.
    public let overallHealth: DoctorHealthStatus

    /// The complete deterministic health-score calculation.
    public let healthScore: DoctorHealthScoreOutput

    /// Command and scanner timing measurements.
    public let durations: DoctorDurationOutput

    /// Logical, recoverable, volume, and node totals.
    public let storage: DoctorStorageOutput

    /// Counts of analyzed nodes by declared risk.
    public let risks: DoctorRiskSummaryOutput

    /// Counts of structured recommendation outcomes.
    public let recommendations: DoctorRecommendationSummaryOutput

    /// Counts of analyzed nodes by deterministic confidence band.
    public let confidence: DoctorConfidenceSummaryOutput

    /// Aggregate warnings that never disclose individual filesystem items.
    public let warnings: [DoctorWarningOutput]

    /// Creates a stable version-one Doctor payload.
    public init(
        path: String,
        overallHealth: DoctorHealthStatus,
        healthScore: DoctorHealthScoreOutput,
        durations: DoctorDurationOutput,
        storage: DoctorStorageOutput,
        risks: DoctorRiskSummaryOutput,
        recommendations: DoctorRecommendationSummaryOutput,
        confidence: DoctorConfidenceSummaryOutput,
        warnings: [DoctorWarningOutput]
    ) {
        schemaVersion = Self.currentSchemaVersion
        command = "doctor"
        self.path = path
        self.overallHealth = overallHealth
        self.healthScore = healthScore
        self.durations = durations
        self.storage = storage
        self.risks = risks
        self.recommendations = recommendations
        self.confidence = confidence
        self.warnings = warnings
    }
}

/// Timing values in seconds for one complete Doctor command.
public struct DoctorDurationOutput: Codable, Equatable, Hashable, Sendable {
    /// Complete StorageEngine analysis duration measured by the CLI.
    public let analysisSeconds: TimeInterval

    /// Filesystem discovery duration reported by the scanner.
    public let scanSeconds: TimeInterval

    /// Creates Doctor timing output.
    public init(analysisSeconds: TimeInterval, scanSeconds: TimeInterval) {
        self.analysisSeconds = analysisSeconds
        self.scanSeconds = scanSeconds
    }
}

/// Storage and node totals used by one Doctor report.
public struct DoctorStorageOutput: Codable, Equatable, Hashable, Sendable {
    /// Logical bytes represented by the complete scan tree.
    public let logicalBytes: UInt64

    /// Deterministically recoverable logical bytes.
    public let recoverableBytes: UInt64

    /// Recoverable bytes as a percentage of logical bytes, clamped from zero through 100.
    public let recoverablePercent: Double

    /// Files represented by the scan.
    public let fileCount: UInt64

    /// Folders represented by the scan.
    public let folderCount: UInt64

    /// Nodes with deterministic intelligence.
    public let analyzedNodes: UInt64

    /// Nodes without deterministic ownership.
    public let unknownNodes: UInt64

    /// Unknown nodes as a percentage of all represented nodes.
    public let unknownPercent: Double

    /// Total capacity of the scanned filesystem volume.
    public let volumeCapacityBytes: UInt64

    /// Used capacity of the scanned filesystem volume.
    public let volumeUsedBytes: UInt64

    /// Free capacity of the scanned filesystem volume.
    public let volumeFreeBytes: UInt64

    /// Used capacity as a percentage of total volume capacity, or `nil` when unavailable.
    public let volumeUsedPercent: Double?

    /// Creates immutable Doctor storage output.
    public init(
        logicalBytes: UInt64,
        recoverableBytes: UInt64,
        recoverablePercent: Double,
        fileCount: UInt64,
        folderCount: UInt64,
        analyzedNodes: UInt64,
        unknownNodes: UInt64,
        unknownPercent: Double,
        volumeCapacityBytes: UInt64,
        volumeUsedBytes: UInt64,
        volumeFreeBytes: UInt64,
        volumeUsedPercent: Double?
    ) {
        self.logicalBytes = logicalBytes
        self.recoverableBytes = recoverableBytes
        self.recoverablePercent = recoverablePercent
        self.fileCount = fileCount
        self.folderCount = folderCount
        self.analyzedNodes = analyzedNodes
        self.unknownNodes = unknownNodes
        self.unknownPercent = unknownPercent
        self.volumeCapacityBytes = volumeCapacityBytes
        self.volumeUsedBytes = volumeUsedBytes
        self.volumeFreeBytes = volumeFreeBytes
        self.volumeUsedPercent = volumeUsedPercent
    }
}

/// Counts of analyzed nodes grouped by declared risk level.
public struct DoctorRiskSummaryOutput: Codable, Equatable, Hashable, Sendable {
    /// All analyzed nodes represented by the risk summary.
    public let total: UInt64

    /// Nodes carrying critical risk.
    public let critical: UInt64

    /// Nodes requiring review.
    public let review: UInt64

    /// Nodes carrying safe risk.
    public let safe: UInt64

    /// Creates an immutable risk summary.
    public init(total: UInt64, critical: UInt64, review: UInt64, safe: UInt64) {
        self.total = total
        self.critical = critical
        self.review = review
        self.safe = safe
    }
}

/// Counts of Doctor recommendation groups.
public struct DoctorRecommendationSummaryOutput: Codable, Equatable, Hashable, Sendable {
    /// All structured recommendations represented by the summary.
    public let total: UInt64

    /// Recommendations declared safe to clean.
    public let safeToClean: UInt64

    /// Review and manual-verification recommendations combined.
    public let requiresReview: UInt64

    /// Recommendations to retain content.
    public let keep: UInt64

    /// Recommendations for system-managed content.
    public let systemManaged: UInt64

    /// Creates an immutable Doctor recommendation summary.
    public init(
        total: UInt64,
        safeToClean: UInt64,
        requiresReview: UInt64,
        keep: UInt64,
        systemManaged: UInt64
    ) {
        self.total = total
        self.safeToClean = safeToClean
        self.requiresReview = requiresReview
        self.keep = keep
        self.systemManaged = systemManaged
    }
}

/// Counts of analyzed nodes in Doctor's fixed confidence bands.
public struct DoctorConfidenceSummaryOutput: Codable, Equatable, Hashable, Sendable {
    /// All analyzed nodes represented by the confidence summary.
    public let total: UInt64

    /// Classifications with confidence at or above 0.9.
    public let high: UInt64

    /// Classifications with confidence from 0.75 up to, but not including, 0.9.
    public let medium: UInt64

    /// Classifications with confidence below 0.75.
    public let low: UInt64

    /// Low-confidence classifications as a percentage of all analyzed nodes.
    public let lowPercent: Double

    /// Creates an immutable confidence summary.
    public init(
        total: UInt64,
        high: UInt64,
        medium: UInt64,
        low: UInt64,
        lowPercent: Double
    ) {
        self.total = total
        self.high = high
        self.medium = medium
        self.low = low
        self.lowPercent = lowPercent
    }
}

/// Aggregate warning categories emitted by Doctor version one.
public enum DoctorWarningCode: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// At least one analyzed node carries critical risk.
    case criticalRisk = "critical-risk"

    /// The scanned filesystem volume is at least 90 percent full.
    case diskNearlyFull = "disk-nearly-full"

    /// At least one node has no deterministic ownership.
    case unknownOwnership = "unknown-ownership"

    /// At least one analyzed node has confidence below 0.75.
    case lowConfidence = "low-confidence"

    /// At least 25 percent of logical bytes are deterministically recoverable.
    case largeRecoverableOpportunity = "large-recoverable-opportunity"

    /// No node was classified by a rule.
    case noMatchingRules = "no-matching-rules"
}

/// One aggregate, path-free Doctor warning.
public struct DoctorWarningOutput: Codable, Equatable, Hashable, Sendable {
    /// The stable warning identifier.
    public let code: DoctorWarningCode

    /// A deterministic human-readable warning.
    public let message: String

    /// Creates an immutable Doctor warning.
    public init(code: DoctorWarningCode, message: String) {
        self.code = code
        self.message = message
    }
}
