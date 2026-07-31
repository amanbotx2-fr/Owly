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
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case schemaVersion
        case name
        case displayName
        case application
        case version
        case author
        case supportedMacOSVersions
        case description
        case priority
        case category
        case pathPatterns
        case owner
        case purpose
        case explanation
        case riskLevel
        case cleanupStrategy
        case confidence
        case safeToDelete
        case references
        case estimatedRecoverableBytes
        case source
    }

    /// Decodes current rules and rules encoded before the versioned schema was introduced.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let name = try container.decode(String.self, forKey: .name)

        id = try container.decode(String.self, forKey: .id)
        schemaVersion =
            try container.decodeIfPresent(RuleVersion.self, forKey: .schemaVersion) ?? .version1
        self.name = name
        displayName = try container.decodeIfPresent(String.self, forKey: .displayName) ?? name
        let application =
            try container.decodeIfPresent(String.self, forKey: .application) ?? name
        self.application = application
        let owner = try container.decode(String.self, forKey: .owner)
        self.owner = owner
        version =
            try container.decodeIfPresent(String.self, forKey: .version)
            ?? RuleSchema.version1MetadataVersion
        author = try container.decodeIfPresent(String.self, forKey: .author) ?? owner
        supportedMacOSVersions =
            try container.decodeIfPresent(
                SupportedMacOSVersions.self,
                forKey: .supportedMacOSVersions
            ) ?? .all
        category = try container.decodeIfPresent(RuleCategory.self, forKey: .category) ?? .other
        pathPatterns = try container.decode([String].self, forKey: .pathPatterns)
        purpose = try container.decode(String.self, forKey: .purpose)
        explanation = try container.decode(String.self, forKey: .explanation)
        description =
            try container.decodeIfPresent(String.self, forKey: .description) ?? explanation
        priority =
            try container.decodeIfPresent(Int.self, forKey: .priority)
            ?? RuleSchema.version1Priority
        riskLevel = try container.decode(RiskLevel.self, forKey: .riskLevel)
        cleanupStrategy = try container.decodeIfPresent(String.self, forKey: .cleanupStrategy)
        confidence = try container.decodeIfPresent(Double.self, forKey: .confidence) ?? 1
        safeToDelete = try container.decodeIfPresent(Bool.self, forKey: .safeToDelete) ?? false
        references = try container.decodeIfPresent([String].self, forKey: .references)
        estimatedRecoverableBytes = try container.decodeIfPresent(
            UInt64.self,
            forKey: .estimatedRecoverableBytes
        )
        source = try container.decodeIfPresent(RuleSource.self, forKey: .source) ?? .builtIn
    }

    /// Encodes all domain metadata carried by the rule.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(id, forKey: .id)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(name, forKey: .name)
        try container.encode(displayName, forKey: .displayName)
        try container.encode(application, forKey: .application)
        try container.encode(version, forKey: .version)
        try container.encode(author, forKey: .author)
        try container.encode(supportedMacOSVersions, forKey: .supportedMacOSVersions)
        try container.encode(description, forKey: .description)
        try container.encode(priority, forKey: .priority)
        try container.encode(category, forKey: .category)
        try container.encode(pathPatterns, forKey: .pathPatterns)
        try container.encode(owner, forKey: .owner)
        try container.encode(purpose, forKey: .purpose)
        try container.encode(explanation, forKey: .explanation)
        try container.encode(riskLevel, forKey: .riskLevel)
        try container.encodeIfPresent(cleanupStrategy, forKey: .cleanupStrategy)
        try container.encode(confidence, forKey: .confidence)
        try container.encode(safeToDelete, forKey: .safeToDelete)
        try container.encodeIfPresent(references, forKey: .references)
        try container.encodeIfPresent(
            estimatedRecoverableBytes,
            forKey: .estimatedRecoverableBytes
        )
        if source != .builtIn {
            try container.encode(source, forKey: .source)
        }
    }
}
