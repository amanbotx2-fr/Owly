import Foundation

/// Renders command responses as deterministic JSON.
public struct JSONPrinter: OutputWriter, Sendable {
    /// The JSON output format.
    public var format: OutputFormat {
        .json
    }

    /// Creates a stateless JSON renderer.
    public init() {}

    /// Encodes one document with stable key ordering.
    public func render(_ document: OutputDocument) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(document)

        guard let output = String(data: data, encoding: .utf8) else {
            throw CLIError.outputEncodingFailed
        }
        return output
    }
}
