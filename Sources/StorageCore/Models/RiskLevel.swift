/// The level of caution Owly associates with a storage item or recommendation.
public enum RiskLevel: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Content that is generally safe to remove, such as temporary caches.
    case safe

    /// Content that requires user review before removal.
    case review

    /// Critical content that should not be removed without exceptional care.
    case critical
}
