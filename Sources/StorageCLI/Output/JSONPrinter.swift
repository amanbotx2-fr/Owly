import Foundation

/// Renders command responses as deterministic JSON.
public struct JSONPrinter: OutputWriter, Sendable {
    /// Whether encoded JSON should include indentation.
    public let prettyPrinted: Bool

    /// The JSON output format.
    public var format: OutputFormat {
        .json
    }

    /// Creates a JSON renderer with caller-selected indentation.
    public init(prettyPrinted: Bool = false) {
        self.prettyPrinted = prettyPrinted
    }

    /// Encodes one document with stable key ordering.
    public func render(_ document: OutputDocument) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        if prettyPrinted {
            encoder.outputFormatting.insert(.prettyPrinted)
        }

        let data: Data
        if let payload = document.payload {
            data = try encoder.encode(payload)
        } else {
            data = try encoder.encode(document)
        }

        guard let output = String(data: data, encoding: .utf8) else {
            throw CLIError.outputEncodingFailed
        }
        return output
    }
}
