import Foundation

struct CustomRuleParser: Sendable {
    func parse(fileURL: URL) throws -> ParsedCustomRuleDocument {
        let data: Data
        do {
            data = try Data(contentsOf: fileURL, options: [.mappedIfSafe])
        } catch {
            throw CustomRuleParsingError(
                code: .fileReadFailed,
                reason: "The custom rule file could not be read.",
                line: nil
            )
        }

        switch fileURL.pathExtension.lowercased() {
        case "json":
            return try parseJSON(data, fileURL: fileURL)
        case "yaml", "yml":
            return try parseYAML(data, fileURL: fileURL)
        default:
            throw CustomRuleParsingError(
                code: .malformedDocument,
                reason: "The custom rule file extension is not supported.",
                line: nil
            )
        }
    }

    private func parseJSON(
        _ data: Data,
        fileURL: URL
    ) throws -> ParsedCustomRuleDocument {
        do {
            let document = try JSONDecoder().decode(CustomRuleDocument.self, from: data)
            return ParsedCustomRuleDocument(
                document: document,
                fileURL: fileURL,
                linesByField: [:]
            )
        } catch {
            throw CustomRuleParsingError(
                code: .malformedDocument,
                reason: "The file is not a valid custom-rule JSON document.",
                line: nil
            )
        }
    }

    private func parseYAML(
        _ data: Data,
        fileURL: URL
    ) throws -> ParsedCustomRuleDocument {
        guard let source = String(data: data, encoding: .utf8) else {
            throw CustomRuleParsingError(
                code: .malformedDocument,
                reason: "The YAML document is not valid UTF-8.",
                line: nil
            )
        }

        let parsed = try CustomYAMLParser().parse(source)
        do {
            let jsonData = try JSONSerialization.data(
                withJSONObject: parsed.object,
                options: [.sortedKeys]
            )
            let document = try JSONDecoder().decode(CustomRuleDocument.self, from: jsonData)
            return ParsedCustomRuleDocument(
                document: document,
                fileURL: fileURL,
                linesByField: parsed.linesByField
            )
        } catch let error as CustomRuleParsingError {
            throw error
        } catch {
            throw CustomRuleParsingError(
                code: .malformedDocument,
                reason: "The YAML fields do not have valid custom-rule value types.",
                line: nil
            )
        }
    }
}

struct CustomRuleParsingError: Error {
    let code: CustomRuleDiagnosticCode
    let reason: String
    let line: Int?
}
