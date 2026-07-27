import Foundation

/// A proposed set of storage cleanup items that has not yet been executed.
public struct CleanupPlan: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// One proposed item in a cleanup plan.
    public struct Item: Codable, Equatable, Hashable, Identifiable, Sendable {
        /// The stable identifier of the cleanup item.
        public let id: UUID

        /// The filesystem path proposed for cleanup.
        public let path: String

        /// The human-readable reason the item appears in the plan.
        public let reason: String

        /// The level of caution associated with the proposed cleanup.
        public let riskLevel: RiskLevel

        /// The estimated amount of storage the item could recover in bytes.
        public let estimatedRecoverableBytes: UInt64

        /// Creates one proposed cleanup item.
        public init(
            id: UUID,
            path: String,
            reason: String,
            riskLevel: RiskLevel,
            estimatedRecoverableBytes: UInt64
        ) {
            self.id = id
            self.path = path
            self.reason = reason
            self.riskLevel = riskLevel
            self.estimatedRecoverableBytes = estimatedRecoverableBytes
        }
    }

    /// The stable identifier of the cleanup plan.
    public let id: UUID

    /// The time at which the plan data was created.
    public let createdAt: Date

    /// The individual proposed cleanup items.
    public let items: [Item]

    /// The plan's total estimated recoverable storage in bytes.
    public let estimatedRecoverableBytes: UInt64

    /// Whether the plan represents a dry run that cannot perform removals.
    public let isDryRun: Bool

    /// Creates a proposed cleanup plan.
    public init(
        id: UUID,
        createdAt: Date,
        items: [Item],
        estimatedRecoverableBytes: UInt64,
        isDryRun: Bool
    ) {
        self.id = id
        self.createdAt = createdAt
        self.items = items
        self.estimatedRecoverableBytes = estimatedRecoverableBytes
        self.isDryRun = isDryRun
    }
}
