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
            let object = try JSONSerialization.jsonObject(with: data)
            let mapping = object as? [String: Any] ?? [:]
            let document = try JSONDecoder().decode(CustomRuleDocument.self, from: data)
            return ParsedCustomRuleDocument(
                document: document,
                fileURL: fileURL,
                linesByField: [:],
                unsupportedFields: unsupportedFields(in: mapping, linesByField: [:])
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
                linesByField: parsed.linesByField,
                unsupportedFields: unsupportedFields(
                    in: parsed.object,
                    linesByField: parsed.linesByField
                )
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

    private func unsupportedFields(
        in mapping: [String: Any],
        linesByField: [String: Int]
    ) -> [UnsupportedCustomRuleField] {
        var fields = mapping.keys
            .filter { !Self.rootFields.contains($0) }
            .map {
                UnsupportedCustomRuleField(name: $0, line: linesByField[$0])
            }

        fields.append(
            contentsOf: unsupportedNestedFields(
                container: "match",
                value: mapping["match"],
                supportedFields: Self.matchFields,
                linesByField: linesByField
            )
        )
        fields.append(
            contentsOf: unsupportedNestedFields(
                container: "supportedMacOSVersions",
                value: mapping["supportedMacOSVersions"],
                supportedFields: Self.macOSVersionFields,
                linesByField: linesByField
            )
        )
        return fields.sorted { $0.name < $1.name }
    }

    private func unsupportedNestedFields(
        container: String,
        value: Any?,
        supportedFields: Set<String>,
        linesByField: [String: Int]
    ) -> [UnsupportedCustomRuleField] {
        guard let mapping = value as? [String: Any] else {
            return []
        }
        return mapping.keys
            .filter { !supportedFields.contains($0) }
            .sorted()
            .map { field in
                let name = "\(container).\(field)"
                return UnsupportedCustomRuleField(
                    name: name,
                    line: linesByField[name] ?? linesByField[container]
                )
            }
    }

    private static let rootFields: Set<String> = [
        "schemaVersion", "id", "extends", "disable", "match", "pathPatterns",
        "recommendation", "confidence", "reason", "displayName", "application", "owner",
        "category", "purpose", "explanation", "risk", "riskLevel", "cleanupStrategy",
        "safeToDelete", "references", "version", "author", "supportedMacOSVersions",
        "description", "priority",
    ]

    private static let matchFields: Set<String> = ["path", "paths"]
    private static let macOSVersionFields: Set<String> = ["minimum", "maximum"]
}

@_spi(Configuration)
public struct CustomRuleParsingError: Error {
    public let code: CustomRuleDiagnosticCode
    public let reason: String
    public let line: Int?
}
