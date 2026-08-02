import Foundation

@_spi(Configuration)
public struct CustomYAMLParseResult {
    public let object: [String: Any]
    public let linesByField: [String: Int]
}

private struct CustomYAMLState {
    var root: [String: Any] = [:]
    var linesByField: [String: Int] = [:]
    var pendingContainer: String?
    var documentMarkerSeen = false
}

@_spi(Configuration)
public struct CustomYAMLParser {
    public init() {}

    public func parse(_ source: String) throws -> CustomYAMLParseResult {
        var state = CustomYAMLState()

        for (offset, rawLine) in source.components(separatedBy: .newlines).enumerated() {
            try consume(rawLine, line: offset + 1, state: &state)
        }

        if let pendingContainer = state.pendingContainer, state.root[pendingContainer] == nil {
            state.root[pendingContainer] = NSNull()
        }
        return CustomYAMLParseResult(
            object: state.root,
            linesByField: state.linesByField
        )
    }

    private func consume(
        _ rawLine: String,
        line lineNumber: Int,
        state: inout CustomYAMLState
    ) throws {
        let uncommented = stripComment(from: rawLine)
        guard !uncommented.trimmingCharacters(in: .whitespaces).isEmpty else {
            return
        }
        guard !uncommented.contains("\t") else {
            throw malformed("YAML indentation must use spaces.", line: lineNumber)
        }

        let trimmed = uncommented.trimmingCharacters(in: .whitespaces)
        if try consumeDocumentMarker(trimmed, line: lineNumber, state: &state) {
            return
        }
        switch uncommented.prefix(while: { $0 == " " }).count {
        case 0:
            try consumeRoot(trimmed, line: lineNumber, state: &state)
        case 2:
            try consumeNested(trimmed, line: lineNumber, state: &state)
        default:
            throw malformed(
                "Custom-rule YAML uses zero or two spaces of indentation.",
                line: lineNumber
            )
        }
    }

    private func consumeDocumentMarker(
        _ line: String,
        line lineNumber: Int,
        state: inout CustomYAMLState
    ) throws -> Bool {
        if line == "..." {
            return true
        }
        guard line == "---" else {
            return false
        }
        guard !state.documentMarkerSeen, state.root.isEmpty else {
            throw malformed("Only one YAML document is supported per file.", line: lineNumber)
        }
        state.documentMarkerSeen = true
        return true
    }

    private func consumeRoot(
        _ line: String,
        line lineNumber: Int,
        state: inout CustomYAMLState
    ) throws {
        let entry = try mappingEntry(line, line: lineNumber)
        guard state.root[entry.key] == nil else {
            throw malformed("YAML field '\(entry.key)' is duplicated.", line: lineNumber)
        }
        state.linesByField[entry.key] = lineNumber
        if let value = entry.value {
            state.root[entry.key] = try scalar(value, line: lineNumber)
            state.pendingContainer = nil
        } else {
            state.pendingContainer = entry.key
        }
    }

    private func consumeNested(
        _ line: String,
        line lineNumber: Int,
        state: inout CustomYAMLState
    ) throws {
        guard let container = state.pendingContainer else {
            throw malformed("Nested YAML values require a parent field.", line: lineNumber)
        }
        if line.hasPrefix("- ") || line == "-" {
            try appendListItem(line, to: container, line: lineNumber, state: &state)
        } else {
            try appendNestedField(line, to: container, line: lineNumber, state: &state)
        }
    }

    private func appendListItem(
        _ line: String,
        to container: String,
        line lineNumber: Int,
        state: inout CustomYAMLState
    ) throws {
        let value = String(line.dropFirst()).trimmingCharacters(in: .whitespaces)
        guard !value.isEmpty else {
            throw malformed("YAML list items cannot be empty.", line: lineNumber)
        }
        var values = state.root[container] as? [Any] ?? []
        values.append(try scalar(value, line: lineNumber))
        state.root[container] = values
    }

    private func appendNestedField(
        _ line: String,
        to container: String,
        line lineNumber: Int,
        state: inout CustomYAMLState
    ) throws {
        var object = state.root[container] as? [String: Any] ?? [:]
        let entry = try mappingEntry(line, line: lineNumber)
        guard let value = entry.value else {
            throw malformed(
                "Custom-rule YAML supports only one level of nested mappings.",
                line: lineNumber
            )
        }
        guard object[entry.key] == nil else {
            throw malformed(
                "YAML field '\(container).\(entry.key)' is duplicated.",
                line: lineNumber
            )
        }
        object[entry.key] = try scalar(value, line: lineNumber)
        state.root[container] = object
        state.linesByField["\(container).\(entry.key)"] = lineNumber
    }
}

private extension CustomYAMLParser {
    private func mappingEntry(
        _ line: String,
        line lineNumber: Int
    ) throws -> (key: String, value: String?) {
        guard let separator = firstUnquotedColon(in: line) else {
            throw malformed("Expected a YAML 'key: value' mapping.", line: lineNumber)
        }
        let key = line[..<separator].trimmingCharacters(in: .whitespaces)
        guard !key.isEmpty else {
            throw malformed("YAML mapping keys cannot be empty.", line: lineNumber)
        }
        let valueStart = line.index(after: separator)
        let value = line[valueStart...].trimmingCharacters(in: .whitespaces)
        return (key, value.isEmpty ? nil : value)
    }

    private func scalar(_ text: String, line: Int) throws -> Any {
        if text.hasPrefix("[") {
            return try inlineList(text, line: line)
        }
        if text.hasPrefix("\"") || text.hasPrefix("'") {
            return try unquoted(text, line: line)
        }
        return try primitiveScalar(text, line: line)
    }

    private func inlineList(_ text: String, line: Int) throws -> [Any] {
        guard text.hasSuffix("]") else {
            throw malformed("The inline YAML list is not closed.", line: line)
        }
        let contents = String(text.dropFirst().dropLast())
        if contents.trimmingCharacters(in: .whitespaces).isEmpty {
            return []
        }
        return try splitInlineList(contents, line: line).map {
            try scalar($0, line: line)
        }
    }

    private func primitiveScalar(_ text: String, line: Int) throws -> Any {
        switch text.lowercased() {
        case "true":
            return true
        case "false":
            return false
        case "null", "~":
            return NSNull()
        default:
            break
        }
        if let integer = Int(text) {
            return integer
        }
        if let number = Double(text), number.isFinite {
            return number
        }
        guard text != "|", text != ">" else {
            throw malformed("Multiline YAML scalars are not supported.", line: line)
        }
        return text
    }

    private func unquoted(_ text: String, line: Int) throws -> String {
        if text.hasPrefix("\"") {
            guard text.hasSuffix("\"") else {
                throw malformed("The quoted YAML value is not closed.", line: line)
            }
            guard
                let data = text.data(using: .utf8),
                let value = try? JSONDecoder().decode(String.self, from: data)
            else {
                throw malformed("The quoted YAML value is invalid.", line: line)
            }
            return value
        }

        guard text.hasSuffix("'") else {
            throw malformed("The quoted YAML value is not closed.", line: line)
        }
        return String(text.dropFirst().dropLast()).replacingOccurrences(of: "''", with: "'")
    }

    private func splitInlineList(_ text: String, line: Int) throws -> [String] {
        var values: [String] = []
        var start = text.startIndex
        var quote: Character?
        var index = text.startIndex

        while index < text.endIndex {
            let character = text[index]
            if character == "\"" || character == "'" {
                quote = quote == character ? nil : (quote ?? character)
            } else if character == ",", quote == nil {
                let value = text[start..<index].trimmingCharacters(in: .whitespaces)
                guard !value.isEmpty else {
                    throw malformed("Inline YAML list items cannot be empty.", line: line)
                }
                values.append(value)
                start = text.index(after: index)
            }
            index = text.index(after: index)
        }
        guard quote == nil else {
            throw malformed("The inline YAML list contains an unclosed quote.", line: line)
        }
        let final = text[start...].trimmingCharacters(in: .whitespaces)
        guard !final.isEmpty else {
            throw malformed("Inline YAML list items cannot be empty.", line: line)
        }
        values.append(final)
        return values
    }

    private func firstUnquotedColon(in text: String) -> String.Index? {
        var quote: Character?
        for index in text.indices {
            let character = text[index]
            if character == "\"" || character == "'" {
                quote = quote == character ? nil : (quote ?? character)
            } else if character == ":", quote == nil {
                return index
            }
        }
        return nil
    }

    private func stripComment(from line: String) -> String {
        var quote: Character?
        var previous: Character?

        for index in line.indices {
            let character = line[index]
            if character == "\"" || character == "'" {
                quote = quote == character ? nil : (quote ?? character)
            } else if character == "#", quote == nil, previous?.isWhitespace != false {
                return String(line[..<index])
            }
            previous = character
        }
        return line
    }

    private func malformed(_ reason: String, line: Int?) -> CustomRuleParsingError {
        CustomRuleParsingError(
            code: .malformedDocument,
            reason: reason,
            line: line
        )
    }
}
