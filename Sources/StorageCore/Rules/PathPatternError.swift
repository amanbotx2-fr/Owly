import Foundation

/// A strongly typed failure produced while parsing a declarative path pattern.
public enum PathPatternError: Error, Equatable, Sendable {
    /// The pattern contains no text.
    case emptyPattern

    /// The pattern contains only whitespace.
    case whitespaceOnlyPattern

    /// A byte sequence supplied to the parser is not valid UTF-8.
    case invalidUTF8

    /// The pattern contains a control character.
    case controlCharacter(pattern: String)

    /// The pattern uses syntax reserved for a future pattern kind.
    case unsupportedSyntax(token: String, pattern: String)

    /// The pattern is not rooted at `/` or `~/`.
    case pathMustBeAbsolute(pattern: String)

    /// The pattern uses an unsupported or incomplete leading path prefix.
    case malformedPrefix(pattern: String)

    /// The pattern contains adjacent path separators.
    case duplicatedSeparator(pattern: String)

    /// The pattern contains a component that would require path normalization.
    case invalidComponent(component: String, pattern: String)
}

extension PathPatternError: LocalizedError {
    /// A human-readable explanation of the pattern failure.
    public var errorDescription: String? {
        switch self {
        case .emptyPattern:
            "A path pattern cannot be empty."
        case .whitespaceOnlyPattern:
            "A path pattern cannot contain only whitespace."
        case .invalidUTF8:
            "The path pattern is not valid UTF-8."
        case .controlCharacter(let pattern):
            "The path pattern contains a control character: \(pattern)"
        case .unsupportedSyntax(let token, let pattern):
            "The path pattern uses unsupported syntax '\(token)': \(pattern)"
        case .pathMustBeAbsolute(let pattern):
            "The path pattern must begin with '/' or '~/': \(pattern)"
        case .malformedPrefix(let pattern):
            "The path pattern has a malformed or incomplete prefix: \(pattern)"
        case .duplicatedSeparator(let pattern):
            "The path pattern contains duplicated separators: \(pattern)"
        case .invalidComponent(let component, let pattern):
            "The path pattern contains invalid component '\(component)': \(pattern)"
        }
    }
}
