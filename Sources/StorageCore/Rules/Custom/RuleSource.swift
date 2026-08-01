/// The origin of a rule in Owly's immutable runtime registry.
public enum RuleSource: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// A rule shipped with Owly.
    case builtIn = "built-in"

    /// A user-defined rule loaded from the custom rule directory.
    case custom

    /// A curated rule loaded from an installed, versioned Rule Pack.
    case rulePack = "rule-pack"

    /// A built-in rule whose explicitly selected fields were replaced by a custom document.
    case customOverride = "custom-override"

    /// A concise human-readable source label.
    public var displayName: String {
        switch self {
        case .builtIn:
            "Built-in Rule"
        case .custom:
            "Custom Rule"
        case .rulePack:
            "Rule Pack"
        case .customOverride:
            "Custom Override"
        }
    }
}
