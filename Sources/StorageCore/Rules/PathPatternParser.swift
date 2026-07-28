import Foundation

/// Parses declarative path strings into immutable version-one path patterns.
///
/// The parser validates syntax only. It does not normalize paths, expand home-directory markers,
/// resolve symbolic links, access the filesystem, or match paths.
public struct PathPatternParser: Sendable {
    private static let futureSyntaxTokens = [
        "glob:",
        "regex:",
        "exclude:",
        "**",
        "*",
        "?",
        "[",
        "]",
        "{",
        "}",
    ]

    /// Creates a stateless path-pattern parser.
    public init() {}

    /// Parses one version-one path pattern.
    public func parse(_ pattern: String) throws -> PathPattern {
        guard !pattern.isEmpty else {
            throw PathPatternError.emptyPattern
        }
        guard !pattern.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw PathPatternError.whitespaceOnlyPattern
        }
        guard !containsControlCharacter(in: pattern) else {
            throw PathPatternError.controlCharacter(pattern: pattern)
        }

        if pattern.hasPrefix("!") {
            throw PathPatternError.unsupportedSyntax(token: "!", pattern: pattern)
        }
        if let token = Self.futureSyntaxTokens.first(where: pattern.contains) {
            throw PathPatternError.unsupportedSyntax(token: token, pattern: pattern)
        }

        try validateRoot(of: pattern)

        guard !pattern.contains("//") else {
            throw PathPatternError.duplicatedSeparator(pattern: pattern)
        }

        let components = pathComponents(of: pattern)
        if let invalidComponent = components.first(where: { $0 == "." || $0 == ".." }) {
            throw PathPatternError.invalidComponent(
                component: String(invalidComponent),
                pattern: pattern
            )
        }

        let kind: PathPatternKind = pattern.hasSuffix("/") ? .directoryPrefix : .exact
        if kind == .directoryPrefix, components.isEmpty {
            throw PathPatternError.malformedPrefix(pattern: pattern)
        }

        return PathPattern(original: pattern, kind: kind)
    }

    /// Parses multiple patterns while preserving their supplied order.
    public func parse(_ patterns: [String]) throws -> [PathPattern] {
        try patterns.map { try parse($0) }
    }

    /// Strictly decodes and parses a UTF-8 byte sequence.
    public func parse(utf8 bytes: [UInt8]) throws -> PathPattern {
        guard let pattern = String(bytes: bytes, encoding: .utf8) else {
            throw PathPatternError.invalidUTF8
        }
        return try parse(pattern)
    }

    private func validateRoot(of pattern: String) throws {
        if pattern == "/" || pattern == "~/" {
            throw PathPatternError.malformedPrefix(pattern: pattern)
        }
        if pattern.hasPrefix("~/") || pattern.hasPrefix("/") {
            return
        }
        if pattern.hasPrefix("~") {
            throw PathPatternError.malformedPrefix(pattern: pattern)
        }
        throw PathPatternError.pathMustBeAbsolute(pattern: pattern)
    }

    private func pathComponents(of pattern: String) -> [Substring] {
        let contentStart =
            pattern.hasPrefix("~/")
            ? pattern.index(pattern.startIndex, offsetBy: 2)
            : pattern.index(after: pattern.startIndex)
        return pattern[contentStart...].split(separator: "/", omittingEmptySubsequences: true)
    }

    private func containsControlCharacter(in pattern: String) -> Bool {
        pattern.unicodeScalars.contains { scalar in
            scalar.value < 0x20 || scalar.value == 0x7F
        }
    }
}
