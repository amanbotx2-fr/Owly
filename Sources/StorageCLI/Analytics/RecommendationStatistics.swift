/// Immutable, nonoverlapping logical-byte totals grouped by recommendation outcome.
struct RecommendationStatistics: Equatable, Sendable {
    /// Bytes directly classified as safe to clean.
    let safeBytes: UInt64

    /// Bytes requiring review or manual verification.
    let reviewBytes: UInt64

    /// Bytes classified as Keep or system managed.
    let keepBytes: UInt64

    /// Bytes without a resolved recommendation.
    let unknownBytes: UInt64
}
