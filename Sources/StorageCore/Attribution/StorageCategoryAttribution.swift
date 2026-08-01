/// Immutable logical-size attribution for one rule-authored storage category.
public struct StorageCategoryAttribution: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The stable category identifier inherited from ``RuleCategory``.
    public let id: String

    /// The human-readable category name.
    public let name: String

    /// The authoritative rule category represented by this bucket.
    public let category: RuleCategory

    /// Nonoverlapping logical bytes attributed to the category.
    public let logicalBytes: UInt64

    /// The number of matched nodes represented by the category.
    public let matchedNodes: UInt64

    /// Creates an immutable category attribution.
    public init(
        category: RuleCategory,
        name: String,
        logicalBytes: UInt64,
        matchedNodes: UInt64
    ) {
        id = category.rawValue
        self.name = name
        self.category = category
        self.logicalBytes = logicalBytes
        self.matchedNodes = matchedNodes
    }
}
