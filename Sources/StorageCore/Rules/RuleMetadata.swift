/// A declarative range of macOS versions supported by a rule.
///
/// A `nil` boundary is open-ended. Version strings use numeric dot-separated components such as
/// `13`, `14.4`, or `15.0.1`; ``RuleValidator`` validates their syntax and ordering.
public struct SupportedMacOSVersions: Codable, Equatable, Hashable, Sendable {
    /// The earliest supported macOS version, or `nil` when no lower bound is declared.
    public let minimum: String?

    /// The latest supported macOS version, or `nil` when no upper bound is declared.
    public let maximum: String?

    /// A compatibility range with no declared version boundaries.
    public static let all = SupportedMacOSVersions()

    /// Creates an immutable macOS compatibility range.
    public init(
        minimum: String? = nil,
        maximum: String? = nil
    ) {
        self.minimum = minimum
        self.maximum = maximum
    }
}

/// Complete descriptive metadata exposed by every loaded rule.
///
/// Schema-version adapters provide conservative values for version-one documents, while
/// version-two documents declare these values explicitly.
public struct RuleMetadata: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The rule's stable identifier.
    public let identifier: String

    /// The human-readable name shown by future rule-inspection interfaces.
    public let displayName: String

    /// The storage category declared by the rule author.
    public let category: RuleCategory

    /// The application or technology described by the rule.
    public let application: String

    /// The independent content version of this rule.
    public let version: String

    /// The person or organization maintaining the rule.
    public let author: String

    /// The rule author's deterministic confidence value from zero through one.
    public let confidence: Double

    /// The caution level declared by the rule author.
    public let riskLevel: RiskLevel

    /// The macOS versions for which the rule is intended.
    public let supportedMacOSVersions: SupportedMacOSVersions

    /// A concise description of the storage knowledge represented by the rule.
    public let description: String

    /// A validated ordering hint reserved for future rule-pack policies.
    ///
    /// Priority is indexed as metadata only. Version two does not alter the existing rule
    /// precedence algorithm.
    public let priority: Int

    /// The stable identifier used by `Identifiable`.
    public var id: String {
        identifier
    }

    /// Creates complete immutable rule metadata.
    public init(
        identifier: String,
        displayName: String,
        category: RuleCategory,
        application: String,
        version: String,
        author: String,
        confidence: Double,
        riskLevel: RiskLevel,
        supportedMacOSVersions: SupportedMacOSVersions,
        description: String,
        priority: Int
    ) {
        self.identifier = identifier
        self.displayName = displayName
        self.category = category
        self.application = application
        self.version = version
        self.author = author
        self.confidence = confidence
        self.riskLevel = riskLevel
        self.supportedMacOSVersions = supportedMacOSVersions
        self.description = description
        self.priority = priority
    }
}
