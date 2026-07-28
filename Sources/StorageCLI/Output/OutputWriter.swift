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

    /// Creates a structured response.
    public init(
        status: Status,
        message: String,
        fields: [String: String] = [:]
    ) {
        self.status = status
        self.message = message
        self.fields = fields
    }
}

/// Renders structured command responses without coupling commands to a presentation format.
public protocol OutputWriter: Sendable {
    /// The output representation produced by this writer.
    var format: OutputFormat { get }

    /// Renders one structured document.
    func render(_ document: OutputDocument) throws -> String
}
