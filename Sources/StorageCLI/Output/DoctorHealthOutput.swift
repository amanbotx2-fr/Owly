/// Overall storage-health states reported by `owly doctor`.
public enum DoctorHealthStatus: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// The deterministic health assessment found no significant concern.
    case healthy

    /// The deterministic health assessment found conditions worth reviewing.
    case needsAttention = "needs-attention"

    /// The deterministic health assessment found a critical classification or condition.
    case critical

    var title: String {
        switch self {
        case .healthy:
            "Healthy"
        case .needsAttention:
            "Needs Attention"
        case .critical:
            "Critical"
        }
    }
}

/// The complete, auditable health-score calculation reported by `owly doctor`.
public struct DoctorHealthScoreOutput: Codable, Equatable, Hashable, Sendable {
    /// The score before deterministic penalties are applied.
    public let base: Int

    /// The final score clamped to the inclusive range from zero through 100.
    public let value: Int

    /// Every penalty contributing to the final score.
    public let penalties: DoctorHealthPenaltyOutput

    /// Creates an immutable health-score calculation.
    public init(
        base: Int,
        value: Int,
        penalties: DoctorHealthPenaltyOutput
    ) {
        self.base = base
        self.value = value
        self.penalties = penalties
    }
}

/// Deterministic penalty values used by the version-one Doctor health score.
public struct DoctorHealthPenaltyOutput: Codable, Equatable, Hashable, Sendable {
    /// Penalty for critical-risk classifications.
    public let criticalRisk: Int

    /// Penalty for recommendations requiring review or manual verification.
    public let reviewRequired: Int

    /// Penalty determined by the proportion of nodes with unknown ownership.
    public let unknownOwnership: Int

    /// Penalty determined by the proportion of analyzed nodes with low confidence.
    public let lowConfidence: Int

    /// Penalty determined by the recoverable-to-logical storage ratio.
    public let recoverableStorage: Int

    /// Penalty determined by volume fullness when capacity is available.
    public let diskFullness: Int

    /// The sum of all version-one penalties.
    public var total: Int {
        criticalRisk
            + reviewRequired
            + unknownOwnership
            + lowConfidence
            + recoverableStorage
            + diskFullness
    }

    /// Creates an immutable set of health-score penalties.
    public init(
        criticalRisk: Int,
        reviewRequired: Int,
        unknownOwnership: Int,
        lowConfidence: Int,
        recoverableStorage: Int,
        diskFullness: Int
    ) {
        self.criticalRisk = criticalRisk
        self.reviewRequired = reviewRequired
        self.unknownOwnership = unknownOwnership
        self.lowConfidence = lowConfidence
        self.recoverableStorage = recoverableStorage
        self.diskFullness = diskFullness
    }
}
