/// A structured command response that can be rendered for humans or machines.
public struct OutputDocument: Codable, Equatable, Hashable, Sendable {
    /// The outcome represented by a document.
    public enum Status: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
        /// The command completed successfully.
        case success

        /// The command could not complete.
        case failure
    }

    /// Whether the response represents success or failure.
    public let status: Status

    /// The primary human-readable response.
    public let message: String

    /// Stable string metadata available to machine consumers.
    public let fields: [String: String]

    /// A typed machine-readable payload, when the command defines one.
    public let payload: OutputPayload?

    /// Creates a structured response.
    public init(
        status: Status,
        message: String,
        fields: [String: String] = [:],
        payload: OutputPayload? = nil
    ) {
        self.status = status
        self.message = message
        self.fields = fields
        self.payload = payload
    }

    private enum CodingKeys: String, CodingKey {
        case status
        case message
        case fields
        case payload
    }

    /// Decodes a generic output document.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        status = try container.decode(Status.self, forKey: .status)
        message = try container.decode(String.self, forKey: .message)
        fields = try container.decode([String: String].self, forKey: .fields)
        payload = try container.decodeIfPresent(OutputPayload.self, forKey: .payload)
    }

    /// Encodes generic document fields and an optional typed payload.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(status, forKey: .status)
        try container.encode(message, forKey: .message)
        try container.encode(fields, forKey: .fields)
        try container.encodeIfPresent(payload, forKey: .payload)
    }
}

/// Machine-readable command payloads supported by the output abstraction.
public enum OutputPayload: Codable, Equatable, Hashable, Sendable {
    /// The versioned output of `owly scan`.
    case scan(ScanCommandOutput)

    /// The versioned output of `owly doctor`.
    case doctor(DoctorCommandOutput)

    /// The versioned output of `owly explain`.
    case explain(ExplainCommandOutput)

    /// The versioned output of `owly search`.
    case search(SearchCommandOutput)

    /// The versioned output of `owly clean`.
    case clean(CleanCommandOutput)

    /// The versioned output of `owly validate-rules`.
    case ruleValidation(RuleValidationCommandOutput)

    /// The independent versioned output of `owly validate-rules --run-tests`.
    case ruleFixtures(RuleFixtureCommandOutput)

    /// The versioned output of `owly packs`.
    case packs(PackCommandOutput)

    /// The versioned output of `owly applications`.
    case applications(ApplicationsCommandOutput)

    /// The independently versioned output of the opt-in Rule Authoring Toolkit.
    case ruleAuthoring(RuleAuthoringCommandOutput)

    private enum CodingKeys: String, CodingKey {
        case command
    }

    /// Decodes a typed command payload using its stable command discriminator.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let command = try container.decode(String.self, forKey: .command)
        if command == "rule-authoring" {
            self = .ruleAuthoring(try RuleAuthoringCommandOutput(from: decoder))
            return
        }
        self = try Self.existingPayload(command: command, decoder: decoder, container: container)
    }

    private static func existingPayload(
        command: String,
        decoder: any Decoder,
        container: KeyedDecodingContainer<CodingKeys>
    ) throws -> Self {
        switch command {
        case "scan":
            return .scan(try ScanCommandOutput(from: decoder))
        case "doctor":
            return .doctor(try DoctorCommandOutput(from: decoder))
        case "explain":
            return .explain(try ExplainCommandOutput(from: decoder))
        case "search":
            return .search(try SearchCommandOutput(from: decoder))
        case "clean":
            return .clean(try CleanCommandOutput(from: decoder))
        case "validate-rules":
            return .ruleValidation(try RuleValidationCommandOutput(from: decoder))
        case "validate-rules-tests":
            return .ruleFixtures(try RuleFixtureCommandOutput(from: decoder))
        case "packs":
            return .packs(try PackCommandOutput(from: decoder))
        case "applications":
            return .applications(try ApplicationsCommandOutput(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(
                forKey: .command,
                in: container,
                debugDescription: "Unsupported command payload."
            )
        }
    }

    /// Encodes the associated command schema without an additional wrapper.
    public func encode(to encoder: any Encoder) throws {
        switch self {
        case .scan(let output):
            try output.encode(to: encoder)
        case .doctor(let output):
            try output.encode(to: encoder)
        case .explain(let output):
            try output.encode(to: encoder)
        case .search(let output):
            try output.encode(to: encoder)
        case .clean(let output):
            try output.encode(to: encoder)
        case .ruleValidation(let output):
            try output.encode(to: encoder)
        case .ruleFixtures(let output):
            try output.encode(to: encoder)
        case .packs(let output):
            try output.encode(to: encoder)
        case .applications(let output):
            try output.encode(to: encoder)
        case .ruleAuthoring(let output):
            try output.encode(to: encoder)
        }
    }
}

/// Renders structured command responses without coupling commands to a presentation format.
public protocol OutputWriter: Sendable {
    /// The output representation produced by this writer.
    var format: OutputFormat { get }

    /// Renders one structured document.
    func render(_ document: OutputDocument) throws -> String
}
