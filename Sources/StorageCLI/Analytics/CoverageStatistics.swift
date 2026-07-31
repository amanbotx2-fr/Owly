/// Immutable node-classification coverage for one completed analysis.
struct CoverageStatistics: Equatable, Sendable {
    /// Nodes with an authoritative rule resolution.
    let recognizedNodes: UInt64

    /// Nodes without an authoritative rule resolution.
    let unknownNodes: UInt64

    /// Recognized nodes divided by all represented nodes, expressed from zero through 100.
    let percentage: Double
}
