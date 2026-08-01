/// Version-one metadata required from every installable Owly Rule Pack.
public struct PackManifest: Codable, Equatable, Hashable, Sendable {
    /// The only manifest schema version supported by this release.
    public static let supportedSchemaVersion = 1

    /// The manifest schema version.
    public let schemaVersion: Int

    /// A globally stable pack identifier, such as `owly-rules-ai`.
    public let id: String

    /// The human-readable pack name.
    public let name: String

    /// The semantic content version of the pack.
    public let version: String

    /// A concise description of the knowledge supplied by the pack.
    public let description: String

    /// The person or organization maintaining the pack.
    public let author: String

    /// The SPDX-compatible license identifier declared by the pack.
    public let license: String

    /// The pack's project or documentation page.
    public let homepage: String

    /// The oldest Owly version that can load the pack.
    public let minimumOwlyVersion: String

    /// Unknown top-level fields retained for nonfatal validation diagnostics.
    public let unknownFields: [String]

    /// Creates immutable pack metadata.
    public init(
        schemaVersion: Int = Self.supportedSchemaVersion,
        id: String,
        name: String,
        version: String,
        description: String,
        author: String,
        license: String,
        homepage: String,
        minimumOwlyVersion: String,
        unknownFields: [String] = []
    ) {
        self.schemaVersion = schemaVersion
        self.id = id
        self.name = name
        self.version = version
        self.description = description
        self.author = author
        self.license = license
        self.homepage = homepage
        self.minimumOwlyVersion = minimumOwlyVersion
        self.unknownFields = unknownFields.sorted()
    }

    private enum CodingKeys: String, CodingKey, CaseIterable {
        case schemaVersion
        case id
        case name
        case version
        case description
        case author
        case license
        case homepage
        case minimumOwlyVersion
    }

    /// Decodes required manifest fields while retaining unknown keys for warnings.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let allFields = try decoder.container(keyedBy: ManifestCodingKey.self)
        let knownFields = Set(CodingKeys.allCases.map(\.rawValue))

        schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        version = try container.decode(String.self, forKey: .version)
        description = try container.decode(String.self, forKey: .description)
        author = try container.decode(String.self, forKey: .author)
        license = try container.decode(String.self, forKey: .license)
        homepage = try container.decode(String.self, forKey: .homepage)
        minimumOwlyVersion = try container.decode(String.self, forKey: .minimumOwlyVersion)
        unknownFields = allFields.allKeys
            .map(\.stringValue)
            .filter { !knownFields.contains($0) }
            .sorted()
    }

    /// Encodes only the supported manifest contract.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(version, forKey: .version)
        try container.encode(description, forKey: .description)
        try container.encode(author, forKey: .author)
        try container.encode(license, forKey: .license)
        try container.encode(homepage, forKey: .homepage)
        try container.encode(minimumOwlyVersion, forKey: .minimumOwlyVersion)
    }
}

private struct ManifestCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int?

    init?(stringValue: String) {
        self.stringValue = stringValue
        intValue = nil
    }

    init?(intValue: Int) {
        stringValue = String(intValue)
        self.intValue = intValue
    }
}
