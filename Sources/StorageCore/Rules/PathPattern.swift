/// An immutable, parsed path pattern ready for later rule matching.
///
/// The original text is preserved exactly. Construction is delegated to ``PathPatternParser`` so
/// every instance follows the supported version-one syntax.
public struct PathPattern: Codable, Equatable, Hashable, Sendable {
    /// The pattern text exactly as supplied to the parser.
    public let original: String

    /// The semantics encoded by the pattern syntax.
    public let kind: PathPatternKind

    init(original: String, kind: PathPatternKind) {
        self.original = original
        self.kind = kind
    }

    /// Decodes and parses a pattern from its single JSON string representation.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        self = try PathPatternParser().parse(container.decode(String.self))
    }

    /// Encodes the preserved pattern text as one JSON string.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(original)
    }
}
