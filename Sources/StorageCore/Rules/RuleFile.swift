/// The immutable, versioned representation of one declarative JSON rule document.
public struct RuleFile: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The stable identifier of the rule.
    public let id: String

    /// The schema version used by the document.
    public let schemaVersion: RuleVersion

    /// The application or technology described by the rule.
    public let application: String

    /// The organization, project, or application that owns the described data.
    public let owner: String

    /// The storage category assigned by the rule author.
    public let category: RuleCategory

    /// The reason the described files or folders exist.
    public let purpose: String

    /// A human-readable explanation of the described storage.
    public let explanation: String

    /// The caution level associated with the described data.
    public let riskLevel: RiskLevel

    /// A declarative description of the supported cleanup approach.
    public let cleanupStrategy: String

    /// The rule author's declared confidence from zero through one.
    public let confidence: Double

    /// Whether the rule author declares the described data safe to delete.
    public let safeToDelete: Bool

    /// Declarative path-pattern strings described by the rule.
    ///
    /// Matching layers must compile these strings with ``PathPatternParser`` before use.
    public let pathPatterns: [String]

    /// Optional documentation or authoritative source references.
    public let references: [String]?

    /// The human-readable rule name required by schema version two.
    public let displayName: String?

    /// The independent rule-content version required by schema version two.
    public let version: String?

    /// The rule maintainer required by schema version two.
    public let author: String?

    /// The macOS compatibility range required by schema version two.
    public let supportedMacOSVersions: SupportedMacOSVersions?

    /// The concise rule description required by schema version two.
    public let description: String?

    /// The validated metadata priority required by schema version two.
    public let priority: Int?

    /// Creates an immutable rule-file representation.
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
            displayName: nil,
            version: nil,
            author: nil,
            supportedMacOSVersions: nil,
            description: nil,
            priority: nil
        )
    }

    /// Creates a rule-file representation with schema-version-two metadata fields.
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
        displayName: String?,
        version: String?,
        author: String?,
        supportedMacOSVersions: SupportedMacOSVersions?,
        description: String?,
        priority: Int?
    ) {
        self.id = id
        self.schemaVersion = schemaVersion
        self.application = application
        self.owner = owner
        self.category = category
        self.purpose = purpose
        self.explanation = explanation
        self.riskLevel = riskLevel
        self.cleanupStrategy = cleanupStrategy
        self.confidence = confidence
        self.safeToDelete = safeToDelete
        self.pathPatterns = pathPatterns
        self.references = references
        self.displayName = displayName
        self.version = version
        self.author = author
        self.supportedMacOSVersions = supportedMacOSVersions
        self.description = description
        self.priority = priority
    }

    /// Complete metadata with schema-version-one compatibility defaults applied.
    public var metadata: RuleMetadata {
        RuleMetadata(
            identifier: id,
            displayName: displayName ?? application,
            category: category,
            application: application,
            version: version ?? RuleSchema.version1MetadataVersion,
            author: author ?? owner,
            confidence: confidence,
            riskLevel: riskLevel,
            supportedMacOSVersions: supportedMacOSVersions ?? .all,
            description: description ?? explanation,
            priority: priority ?? RuleSchema.version1Priority
        )
    }

    /// Converts a validated rule document into Owly's shared domain model.
    public var rule: Rule {
        Rule(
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
            displayName: metadata.displayName,
            version: metadata.version,
            author: metadata.author,
            supportedMacOSVersions: metadata.supportedMacOSVersions,
            description: metadata.description,
            priority: metadata.priority
        )
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case schemaVersion
        case application
        case owner
        case category
        case purpose
        case explanation
        case riskLevel
        case cleanupStrategy
        case confidence
        case safeToDelete
        case pathPatterns
        case references
        case displayName
        case version
        case author
        case supportedMacOSVersions
        case description
        case priority
    }

    /// Decodes a rule while preserving invalid enum values for typed loader errors.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let categoryValue = try container.decode(String.self, forKey: .category)
        let riskLevelValue = try container.decode(String.self, forKey: .riskLevel)

        guard let category = RuleCategory(rawValue: categoryValue) else {
            throw RuleFileDecodingError.invalidEnumValue(
                field: CodingKeys.category.rawValue,
                value: categoryValue
            )
        }
        guard let riskLevel = RiskLevel(rawValue: riskLevelValue) else {
            throw RuleFileDecodingError.invalidEnumValue(
                field: CodingKeys.riskLevel.rawValue,
                value: riskLevelValue
            )
        }

        id = try container.decode(String.self, forKey: .id)
        schemaVersion = try container.decode(RuleVersion.self, forKey: .schemaVersion)
        application = try container.decode(String.self, forKey: .application)
        owner = try container.decode(String.self, forKey: .owner)
        self.category = category
        purpose = try container.decode(String.self, forKey: .purpose)
        explanation = try container.decode(String.self, forKey: .explanation)
        self.riskLevel = riskLevel
        cleanupStrategy = try container.decode(String.self, forKey: .cleanupStrategy)
        confidence = try container.decode(Double.self, forKey: .confidence)
        safeToDelete = try container.decode(Bool.self, forKey: .safeToDelete)
        pathPatterns = try container.decode([String].self, forKey: .pathPatterns)
        references = try container.decodeIfPresent([String].self, forKey: .references)
        displayName = try container.decodeIfPresent(String.self, forKey: .displayName)
        version = try container.decodeIfPresent(String.self, forKey: .version)
        author = try container.decodeIfPresent(String.self, forKey: .author)
        supportedMacOSVersions = try container.decodeIfPresent(
            SupportedMacOSVersions.self,
            forKey: .supportedMacOSVersions
        )
        description = try container.decodeIfPresent(String.self, forKey: .description)
        priority = try container.decodeIfPresent(Int.self, forKey: .priority)
    }

    /// Encodes the stable, flat JSON schema used by rule files.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(id, forKey: .id)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(application, forKey: .application)
        try container.encode(owner, forKey: .owner)
        try container.encode(category.rawValue, forKey: .category)
        try container.encode(purpose, forKey: .purpose)
        try container.encode(explanation, forKey: .explanation)
        try container.encode(riskLevel.rawValue, forKey: .riskLevel)
        try container.encode(cleanupStrategy, forKey: .cleanupStrategy)
        try container.encode(confidence, forKey: .confidence)
        try container.encode(safeToDelete, forKey: .safeToDelete)
        try container.encode(pathPatterns, forKey: .pathPatterns)
        try container.encodeIfPresent(references, forKey: .references)

        if schemaVersion == .version2 {
            try container.encodeIfPresent(displayName, forKey: .displayName)
            try container.encodeIfPresent(version, forKey: .version)
            try container.encodeIfPresent(author, forKey: .author)
            try container.encodeIfPresent(
                supportedMacOSVersions,
                forKey: .supportedMacOSVersions
            )
            try container.encodeIfPresent(description, forKey: .description)
            try container.encodeIfPresent(priority, forKey: .priority)
        }
    }
}

enum RuleFileDecodingError: Error, Equatable, Sendable {
    case invalidEnumValue(field: String, value: String)
}
