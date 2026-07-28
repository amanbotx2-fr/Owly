import Foundation

/// A strongly typed failure produced while preparing validated rules for resolution.
public enum RuleResolverError: Error, Equatable, Sendable {
    /// A rule contains no path patterns and therefore cannot produce a compiled representation.
    case missingPathPatterns(ruleID: String)

    /// A path string in a validated rule cannot be represented by the current pattern engine.
    case invalidPathPattern(
        ruleID: String,
        patternIndex: Int,
        pattern: String,
        reason: PathPatternError
    )
}

extension RuleResolverError: LocalizedError {
    /// A human-readable explanation of the resolver-preparation failure.
    public var errorDescription: String? {
        switch self {
        case .missingPathPatterns(let ruleID):
            "Rule '\(ruleID)' must contain at least one path pattern before compilation."
        case .invalidPathPattern(let ruleID, let patternIndex, let pattern, let reason):
            "Rule '\(ruleID)' has invalid path pattern \(patternIndex) '\(pattern)': "
                + (reason.errorDescription ?? "Unknown path-pattern error.")
        }
    }
}
