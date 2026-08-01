/// A deterministic knowledge entry describing a known storage location.
public struct Rule: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The stable, human-readable identifier of the rule.
    public let id: String

    /// The persisted schema version from which the rule was loaded.
    public let schemaVersion: RuleVersion

    /// The display name of the known application or technology.
    public let name: String

    /// The human-readable rule name exposed by the knowledge registry.
    public let displayName: String

    /// The application or technology described by the rule.
    public let application: String

    /// The independent content version of this rule.
    public let version: String

    /// The person or organization maintaining this rule.
    public let author: String

    /// The macOS compatibility range declared for this rule.
    public let supportedMacOSVersions: SupportedMacOSVersions

    /// A concise description of the storage knowledge represented by this rule.
    public let description: String

    /// A validated metadata priority reserved for future rule-pack policies.
    public let priority: Int

    /// The storage category assigned by the rule author.
    public let category: RuleCategory

    /// The declarative path-pattern text associated with the rule.
    ///
    /// Matching layers must compile these strings with ``PathPatternParser`` before use.
    public let pathPatterns: [String]

    /// The application or technology that owns matching paths.
    public let owner: String

    /// The purpose of the matching files or folders.
    public let purpose: String

    /// The human-readable explanation supplied by the knowledge entry.
    public let explanation: String

    /// The level of caution associated with matching content.
    public let riskLevel: RiskLevel

    /// A deterministic cleanup strategy description, when the rule defines one.
    public let cleanupStrategy: String?

    /// The rule author's declared confidence from zero through one.
    public let confidence: Double

    /// Whether the rule author declares the described content safe to delete.
    public let safeToDelete: Bool

    /// Optional documentation or authoritative references for the rule.
    public let references: [String]?

    /// The rule's storage recovery estimate in bytes, when known.
    public let estimatedRecoverableBytes: UInt64?

    /// The registry source that supplied this rule.
    public let source: RuleSource

    /// The supplying Rule Pack identifier, present only when ``source`` is `rule-pack`.
    public let sourceIdentifier: String?

    /// Complete metadata used by registry and diagnostics APIs.
    public var metadata: RuleMetadata {
        RuleMetadata(
            identifier: id,
            displayName: displayName,
            category: category,
            application: application,
            version: version,
            author: author,
            confidence: confidence,
            riskLevel: riskLevel,
            supportedMacOSVersions: supportedMacOSVersions,
            description: description,
            priority: priority
        )
    }

    /// Creates a deterministic storage knowledge rule.
    public init(
        id: String,
        name: String,
        pathPatterns: [String],
        owner: String,
        purpose: String,
        explanation: String,
        riskLevel: RiskLevel,
        cleanupStrategy: String? = nil,
        estimatedRecoverableBytes: UInt64? = nil
    ) {
        self.id = id
        schemaVersion = .version1
        self.name = name
        displayName = name
        application = name
        version = RuleSchema.version1MetadataVersion
        author = owner
        supportedMacOSVersions = .all
        description = explanation
        priority = RuleSchema.version1Priority
        category = .other
        self.pathPatterns = pathPatterns
        self.owner = owner
        self.purpose = purpose
        self.explanation = explanation
        self.riskLevel = riskLevel
        self.cleanupStrategy = cleanupStrategy
        confidence = 1
        safeToDelete = false
        references = nil
        self.estimatedRecoverableBytes = estimatedRecoverableBytes
        source = .builtIn
        sourceIdentifier = nil
    }

    /// Creates a rule loaded from a validated declarative rule file.
    public init(
        id: String,
        schemaVersion: RuleVersion,
        application: String,
        owner: String,
        category: RuleCategory,
        purpose: String,
        explanation: String,
        riskLevel: RiskLevel,
        cleanupStrategy: String,
        confidence: Double,
        safeToDelete: Bool,
        pathPatterns: [String],
        references: [String]? = nil
    ) {
        self.init(
            id: id,
            schemaVersion: schemaVersion,
            application: application,
            owner: owner,
            category: category,
            purpose: purpose,
            explanation: explanation,
            riskLevel: riskLevel,
            cleanupStrategy: cleanupStrategy,
            confidence: confidence,
            safeToDelete: safeToDelete,
            pathPatterns: pathPatterns,
            references: references,
            displayName: application,
            version: RuleSchema.version1MetadataVersion,
            author: owner,
            supportedMacOSVersions: .all,
            description: explanation,
            priority: RuleSchema.version1Priority
        )
    }

    /// Creates a rule with complete versioned knowledge-base metadata.
    public init(
        id: String,
        schemaVersion: RuleVersion,
        application: String,
        owner: String,
        category: RuleCategory,
        purpose: String,
        explanation: String,
        riskLevel: RiskLevel,
        cleanupStrategy: String,
        confidence: Double,
        safeToDelete: Bool,
        pathPatterns: [String],
        references: [String]?,
        displayName: String,
        version: String,
        author: String,
        supportedMacOSVersions: SupportedMacOSVersions,
        description: String,
        priority: Int,
        source: RuleSource = .builtIn,
        sourceIdentifier: String? = nil,
        estimatedRecoverableBytes: UInt64? = nil
    ) {
        self.id = id
        self.schemaVersion = schemaVersion
        name = displayName
        self.displayName = displayName
        self.application = application
        self.version = version
        self.author = author
        self.supportedMacOSVersions = supportedMacOSVersions
        self.description = description
        self.priority = priority
        self.category = category
        self.pathPatterns = pathPatterns
        self.owner = owner
        self.purpose = purpose
        self.explanation = explanation
        self.riskLevel = riskLevel
        self.cleanupStrategy = cleanupStrategy
        self.confidence = confidence
        self.safeToDelete = safeToDelete
        self.references = references
        self.estimatedRecoverableBytes = estimatedRecoverableBytes
        self.source = source
        self.sourceIdentifier = sourceIdentifier
    }

}
