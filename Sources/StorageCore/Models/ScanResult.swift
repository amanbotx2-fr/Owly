import Foundation

/// The immutable output data produced by one completed storage scan.
public struct ScanResult: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The stable identifier of the scan.
    public let id: UUID

    /// The root of the scanned file and folder hierarchy.
    public let root: ScanNode

    /// Capacity and item-count totals for the scan.
    public let summary: StorageSummary

    /// The time at which the scan began.
    public let startedAt: Date

    /// The time at which the scan completed.
    public let completedAt: Date

    /// The measured scan duration in seconds.
    public let durationInSeconds: TimeInterval

    /// Creates the result data for a completed scan.
    public init(
        id: UUID,
        root: ScanNode,
        summary: StorageSummary,
        startedAt: Date,
        completedAt: Date,
        durationInSeconds: TimeInterval
    ) {
        self.id = id
        self.root = root
        self.summary = summary
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.durationInSeconds = durationInSeconds
    }
}
