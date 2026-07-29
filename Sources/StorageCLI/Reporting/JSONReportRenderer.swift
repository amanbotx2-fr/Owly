import Foundation

/// Renders one report as versioned deterministic JSON.
public struct JSONReportRenderer: ReportRenderer, Sendable {
    /// Whether output should include stable human-friendly indentation.
    public let prettyPrinted: Bool

    /// Creates a JSON report renderer.
    public init(prettyPrinted: Bool = false) {
        self.prettyPrinted = prettyPrinted
    }

    /// Encodes the supplied document with sorted keys and ISO 8601 dates.
    public func render(_ document: ReportDocument) throws -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        if prettyPrinted {
            encoder.outputFormatting.insert(.prettyPrinted)
        }

        do {
            let data = try encoder.encode(document)
            guard let output = String(data: data, encoding: .utf8) else {
                throw ReportError.renderingFailed(format: .json)
            }
            return output
        } catch let error as ReportError {
            throw error
        } catch {
            throw ReportError.renderingFailed(format: .json)
        }
    }
}
