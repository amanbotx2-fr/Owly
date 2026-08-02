import CoreFoundation
import Foundation
@_spi(Configuration) import StorageCore

struct ConfigurationYAMLParsingError: Error, Equatable {
    let reason: String
    let line: Int?
    let isDuplicate: Bool
}

/// Adapts Owly's dependency-free custom-rule YAML parser to the configuration hierarchy.
struct ConfigurationYAMLParser: Sendable {
    func parse(_ source: String) throws -> ConfigurationDocument {
        let blocks = try topLevelBlocks(source)
        var state = ConfigurationYAMLState()

        for block in blocks {
            try consume(block, state: &state)
        }

        return ConfigurationDocument(
            values: state.values,
            linesByKey: state.lines,
            declaredSections: state.sections
        )
    }

    private func consume(
        _ block: [ConfigurationSourceLine],
        state: inout ConfigurationYAMLState
    ) throws {
        let parsedHeader = try parseFragment([block[0]])
        guard let root = parsedHeader.object.keys.first else {
            return
        }
        guard !state.sections.contains(root), state.values[root] == nil else {
            throw ConfigurationYAMLParsingError(
                reason: "YAML field '\(root)' is duplicated.",
                line: block[0].number,
                isDuplicate: true
            )
        }

        if block.count == 1 || !(parsedHeader.object[root] is NSNull) {
            let parsed = try parseFragment(block)
            try merge(
                parsed.object,
                prefix: nil,
                parsedLines: parsed.linesByField,
                sourceLines: block,
                state: &state
            )
            return
        }

        state.sections.insert(root)
        state.lines[root] = block[0].number
        let body = try nestedBody(block)
        let parsedBody = try parseFragment(body)
        try merge(
            parsedBody.object,
            prefix: root,
            parsedLines: parsedBody.linesByField,
            sourceLines: body,
            state: &state
        )
    }

    private func nestedBody(
        _ block: [ConfigurationSourceLine]
    ) throws -> [ConfigurationSourceLine] {
        try block.dropFirst().map { sourceLine in
            guard sourceLine.text.hasPrefix("  ") else {
                throw ConfigurationYAMLParsingError(
                    reason: "Nested configuration values use two spaces per level.",
                    line: sourceLine.number,
                    isDuplicate: false
                )
            }
            return ConfigurationSourceLine(
                number: sourceLine.number,
                text: String(sourceLine.text.dropFirst(2))
            )
        }
    }

    private func topLevelBlocks(
        _ source: String
    ) throws -> [[ConfigurationSourceLine]] {
        var blocks: [[ConfigurationSourceLine]] = []
        var current: [ConfigurationSourceLine] = []

        for (offset, text) in source.components(separatedBy: .newlines).enumerated() {
            let line = ConfigurationSourceLine(number: offset + 1, text: text)
            let trimmed = text.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("#") || trimmed == "---" || trimmed == "..." {
                continue
            }
            guard !text.contains("\t") else {
                throw ConfigurationYAMLParsingError(
                    reason: "YAML indentation must use spaces.",
                    line: line.number,
                    isDuplicate: false
                )
            }

            if text.first?.isWhitespace == false {
                if !current.isEmpty {
                    blocks.append(current)
                }
                current = [line]
            } else {
                guard !current.isEmpty else {
                    throw ConfigurationYAMLParsingError(
                        reason: "Nested configuration values require a top-level section.",
                        line: line.number,
                        isDuplicate: false
                    )
                }
                current.append(line)
            }
        }
        if !current.isEmpty {
            blocks.append(current)
        }
        return blocks
    }

    private func parseFragment(
        _ lines: [ConfigurationSourceLine]
    ) throws -> CustomYAMLParseResult {
        do {
            return try CustomYAMLParser().parse(
                lines.map(\.text).joined(separator: "\n")
            )
        } catch let error as CustomRuleParsingError {
            let originalLine = error.line.flatMap { localLine in
                lines.indices.contains(localLine - 1) ? lines[localLine - 1].number : nil
            }
            throw ConfigurationYAMLParsingError(
                reason: error.reason,
                line: originalLine,
                isDuplicate: error.reason.contains("duplicated")
            )
        } catch {
            throw ConfigurationYAMLParsingError(
                reason: "The YAML document could not be parsed.",
                line: lines.first?.number,
                isDuplicate: false
            )
        }
    }
}

private extension ConfigurationYAMLParser {
    private func merge(
        _ object: [String: Any],
        prefix: String?,
        parsedLines: [String: Int],
        sourceLines: [ConfigurationSourceLine],
        state: inout ConfigurationYAMLState
    ) throws {
        for key in object.keys.sorted() {
            let fullKey = [prefix, key].compactMap { $0 }.joined(separator: ".")
            let value = object[key] as Any
            if let mapping = value as? [String: Any] {
                state.sections.insert(fullKey)
                try merge(
                    mapping,
                    prefix: fullKey,
                    parsedLines: prefixedLines(parsedLines, prefix: key),
                    sourceLines: sourceLines,
                    state: &state
                )
            } else {
                guard state.values[fullKey] == nil else {
                    throw ConfigurationYAMLParsingError(
                        reason: "YAML field '\(fullKey)' is duplicated.",
                        line: originalLine(parsedLines[key], sourceLines: sourceLines),
                        isDuplicate: true
                    )
                }
                state.values[fullKey] = scalar(value)
                state.lines[fullKey] = originalLine(parsedLines[key], sourceLines: sourceLines)
            }
        }
    }

    private func scalar(_ value: Any) -> ConfigurationScalar {
        if let value = value as? String {
            return .string(value)
        }
        if let number = value as? NSNumber {
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                return .boolean(number.boolValue)
            }
            if number.doubleValue.rounded() == number.doubleValue {
                return .integer(number.intValue)
            }
            return .unsupported("number")
        }
        if value is NSNull {
            return .unsupported("null")
        }
        if value is [Any] {
            return .unsupported("array")
        }
        return .unsupported("value")
    }

    private func prefixedLines(
        _ lines: [String: Int],
        prefix: String
    ) -> [String: Int] {
        Dictionary(
            uniqueKeysWithValues: lines.compactMap { key, value in
                guard key.hasPrefix(prefix + ".") else {
                    return nil
                }
                return (String(key.dropFirst(prefix.count + 1)), value)
            })
    }

    private func originalLine(
        _ localLine: Int?,
        sourceLines: [ConfigurationSourceLine]
    ) -> Int? {
        guard let localLine, sourceLines.indices.contains(localLine - 1) else {
            return sourceLines.first?.number
        }
        return sourceLines[localLine - 1].number
    }
}

private struct ConfigurationSourceLine {
    let number: Int
    let text: String
}

private struct ConfigurationYAMLState {
    var values: [String: ConfigurationScalar] = [:]
    var lines: [String: Int] = [:]
    var sections: Set<String> = []
}
