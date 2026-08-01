/// Immutable storage attribution for one application declared by matched rule metadata.
public struct ApplicationAttribution: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The exact stable application identifier supplied by rule metadata.
    ///
    /// Version one intentionally uses the rule-authored application name without normalization.
    public let id: String

    /// The human-readable application name supplied by rule metadata.
    public let name: String

    /// All nonoverlapping logical bytes attributed to this application.
    public let totalBytes: UInt64

    /// Existing recoverable-space estimates, capped to nonoverlapping attributed bytes.
    public let recoverableBytes: UInt64

    /// Logical bytes carrying a safe-to-clean recommendation.
    public let safeBytes: UInt64

    /// Logical bytes requiring review or manual verification.
    public let reviewBytes: UInt64

    /// Logical bytes carrying a keep or system-managed recommendation.
    public let keepBytes: UInt64

    /// Logical bytes without a recommendation beneath an attributed application hierarchy.
    public let unknownBytes: UInt64

    /// Distinct matched rule identifiers in deterministic alphabetical order.
    public let matchedRules: [String]

    /// The number of rule-matched nodes attributed to this application.
    public let matchedNodes: UInt64

    /// The number of unmatched descendant nodes attributed through a matched ancestor.
    public let unknownNodes: UInt64

    /// Logical category buckets ordered by size and then name.
    public let storageCategories: [StorageCategoryAttribution]

    /// Matched-node coverage within this application's attributed hierarchy, from zero to 100.
    public let coveragePercentage: Double

    /// Creates immutable application attribution.
    public init(
        id: String,
        name: String,
        totalBytes: UInt64,
        recoverableBytes: UInt64,
        safeBytes: UInt64,
        reviewBytes: UInt64,
        keepBytes: UInt64,
        unknownBytes: UInt64,
        matchedRules: [String],
        matchedNodes: UInt64,
        unknownNodes: UInt64,
        storageCategories: [StorageCategoryAttribution],
        coveragePercentage: Double
    ) {
        self.id = id
        self.name = name
        self.totalBytes = totalBytes
        self.recoverableBytes = recoverableBytes
        self.safeBytes = safeBytes
        self.reviewBytes = reviewBytes
        self.keepBytes = keepBytes
        self.unknownBytes = unknownBytes
        self.matchedRules = matchedRules
        self.matchedNodes = matchedNodes
        self.unknownNodes = unknownNodes
        self.storageCategories = storageCategories
        self.coveragePercentage = coveragePercentage
    }
}
