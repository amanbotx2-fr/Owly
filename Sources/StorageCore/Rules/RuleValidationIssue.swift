import Foundation

/// Strongly typed schema and metadata failures introduced by scalable rule validation.
///
/// This separate error type preserves the exhaustive public ``RuleError`` contract from v1.0.0.
public enum RuleValidationIssue: Error, Equatable, Sendable {
    /// A metadata field required by the active schema is absent.
    case missingMetadata(field: String, ruleID: String)

    /// A path pattern cannot be compiled by the active pattern schema.
    case malformedPathPattern(
        ruleID: String,
        patternIndex: Int,
        pattern: String,
        reason: PathPatternError
    )

    /// A declared priority falls outside the supported range.
    case invalidPriority(ruleID: String, value: Int)

    /// A macOS compatibility boundary is not a numeric dot-separated version.
    case invalidMacOSVersion(field: String, value: String, ruleID: String)

    /// A macOS compatibility range declares a maximum lower than its minimum.
    case invalidMacOSVersionRange(
        minimum: String,
        maximum: String,
        ruleID: String
    )
}

extension RuleValidationIssue: LocalizedError {
    /// A deterministic human-readable explanation of the validation issue.
    public var errorDescription: String? {
        switch self {
        case .missingMetadata(let field, let ruleID):
            "Rule '\(ruleID)' is missing required metadata field '\(field)'."
        case .malformedPathPattern(let ruleID, let patternIndex, let pattern, let reason):
            "Rule '\(ruleID)' has malformed path pattern \(patternIndex) '\(pattern)': "
                + (reason.errorDescription ?? "Unknown path-pattern error.")
        case .invalidPriority(let ruleID, let value):
            "Rule '\(ruleID)' has invalid priority \(value); expected "
                + "\(RuleSchema.supportedPriorityRange.lowerBound)..."
                + "\(RuleSchema.supportedPriorityRange.upperBound)."
        case .invalidMacOSVersion(let field, let value, let ruleID):
            "Rule '\(ruleID)' has invalid macOS version '\(value)' in '\(field)'."
        case .invalidMacOSVersionRange(let minimum, let maximum, let ruleID):
            "Rule '\(ruleID)' has reversed macOS version range \(minimum)...\(maximum)."
        }
    }

    var diagnosticCode: RuleDiagnosticCode {
        switch self {
        case .missingMetadata:
            .missingMetadata
        case .malformedPathPattern:
            .malformedPathPattern
        case .invalidPriority:
            .invalidPriority
        case .invalidMacOSVersion:
            .invalidMacOSVersion
        case .invalidMacOSVersionRange:
            .invalidMacOSVersionRange
        }
    }

    var ruleIdentifier: String {
        switch self {
        case .missingMetadata(_, let ruleID),
            .malformedPathPattern(let ruleID, _, _, _),
            .invalidPriority(let ruleID, _),
            .invalidMacOSVersion(_, _, let ruleID),
            .invalidMacOSVersionRange(_, _, let ruleID):
            ruleID
        }
    }

    var compatibilityError: RuleError {
        switch self {
        case .missingMetadata(let field, let ruleID):
            .missingRequiredField(field: field, source: ruleID)
        case .malformedPathPattern(let ruleID, let patternIndex, _, _):
            .invalidFieldType(
                field: "pathPatterns[\(patternIndex)]",
                source: ruleID
            )
        case .invalidPriority(let ruleID, _):
            .invalidFieldType(field: "priority", source: ruleID)
        case .invalidMacOSVersion(let field, _, let ruleID):
            .invalidFieldType(field: field, source: ruleID)
        case .invalidMacOSVersionRange(_, _, let ruleID):
            .invalidFieldType(
                field: "supportedMacOSVersions",
                source: ruleID
            )
        }
    }
}
