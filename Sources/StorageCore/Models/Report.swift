import Foundation

/// A serializable Owly report composed from scan and optional analysis data.
public struct Report: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The stable identifier of the report.
    public let id: UUID

    /// The human-readable report title.
    public let title: String

    /// The time at which the report was generated.
    public let generatedAt: Date

    /// The scan data represented by the report.
    public let scanResult: ScanResult

    /// The associated intelligence data, when analysis has been completed.
    public let intelligenceResult: IntelligenceResult?

    /// The associated cleanup proposal, when one has been prepared.
    public let cleanupPlan: CleanupPlan?

    /// Creates a serializable Owly report.
    public init(
        id: UUID,
        title: String,
        generatedAt: Date,
        scanResult: ScanResult,
        intelligenceResult: IntelligenceResult? = nil,
        cleanupPlan: CleanupPlan? = nil
    ) {
        self.id = id
        self.title = title
        self.generatedAt = generatedAt
        self.scanResult = scanResult
        self.intelligenceResult = intelligenceResult
        self.cleanupPlan = cleanupPlan
    }
}
