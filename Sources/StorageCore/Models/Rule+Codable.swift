extension Rule {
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
        case sourceIdentifier
    }

    /// Decodes current rules and rules encoded before versioned schemas and provenance metadata.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let name = try container.decode(String.self, forKey: .name)

        id = try container.decode(String.self, forKey: .id)
        schemaVersion =
            try container.decodeIfPresent(RuleVersion.self, forKey: .schemaVersion) ?? .version1
        self.name = name
        displayName = try container.decodeIfPresent(String.self, forKey: .displayName) ?? name
        application = try container.decodeIfPresent(String.self, forKey: .application) ?? name
        owner = try container.decode(String.self, forKey: .owner)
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
        sourceIdentifier = try container.decodeIfPresent(String.self, forKey: .sourceIdentifier)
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
        try container.encodeIfPresent(sourceIdentifier, forKey: .sourceIdentifier)
    }
}
