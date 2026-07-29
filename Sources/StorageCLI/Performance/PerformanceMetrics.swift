/// Immutable measurements captured for one benchmark sample.
public struct PerformanceMetrics: Codable, Equatable, Hashable, Sendable {
    /// Total measured wall-clock duration across all iterations.
    public let totalDurationSeconds: Double

    /// Number of times the measured operation was executed.
    public let iterations: UInt64

    /// Total logical work units processed across all iterations.
    public let processedUnits: UInt64

    /// Logical work units processed per second.
    public let unitsPerSecond: Double

    /// Process-wide peak resident memory observed after the sample, when available.
    public let peakResidentMemoryBytes: UInt64?

    /// Creates an immutable benchmark measurement.
    public init(
        totalDurationSeconds: Double,
        iterations: UInt64,
        processedUnits: UInt64,
        peakResidentMemoryBytes: UInt64? = nil
    ) {
        let duration = max(0, totalDurationSeconds)

        self.totalDurationSeconds = duration
        self.iterations = iterations
        self.processedUnits = processedUnits
        unitsPerSecond =
            duration > 0
            ? Double(processedUnits) / duration
            : 0
        self.peakResidentMemoryBytes = peakResidentMemoryBytes
    }

    /// Average wall-clock duration of one measured iteration.
    public var averageDurationSeconds: Double {
        guard iterations > 0 else {
            return 0
        }
        return totalDurationSeconds / Double(iterations)
    }
}
