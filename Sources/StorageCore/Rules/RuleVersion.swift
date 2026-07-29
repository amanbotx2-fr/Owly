/// A numeric version identifying the JSON representation of an Owly rule file.
///
/// Unknown numeric values can be decoded so validation can report an unsupported version rather
/// than treating a future rule document as malformed JSON.
public struct RuleVersion: RawRepresentable, Codable, Equatable, Hashable, Sendable {
    /// The integer stored in the rule document.
    public let rawValue: Int

    /// The initial Owly rule-file schema.
    public static let version1 = RuleVersion(rawValue: 1)

    /// The metadata-complete rule-file schema.
    public static let version2 = RuleVersion(rawValue: 2)

    /// Creates a rule schema version from its persisted integer.
    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    /// Decodes a schema version from a single JSON integer.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        rawValue = try container.decode(Int.self)
    }

    /// Encodes a schema version as a single JSON integer.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}
