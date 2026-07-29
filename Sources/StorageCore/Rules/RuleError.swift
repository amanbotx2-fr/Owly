import Foundation

/// Strongly typed failures produced while decoding, validating, or loading rule files.
public enum RuleError: Error, Equatable, Sendable {
    /// A loader URL is not a file URL.
    case unsupportedURL(String)

    /// A rule file could not be read.
    case fileReadFailed(path: String)

    /// A rules directory could not be enumerated.
    case directoryReadFailed(path: String)

    /// The bundled rules directory is unavailable.
    case bundledRulesUnavailable

    /// A document does not contain valid JSON for a rule.
    case malformedJSON(source: String)

    /// A required JSON field is absent.
    case missingRequiredField(field: String, source: String)

    /// A JSON field contains a value of the wrong type.
    case invalidFieldType(field: String, source: String)

    /// A JSON enum field contains an unknown value.
    case invalidEnumValue(field: String, value: String, source: String)

    /// The rule-file version is not supported by this release.
    case unsupportedSchemaVersion(version: Int, ruleID: String)

    /// A required string or collection element is empty.
    case emptyRequiredField(field: String, ruleID: String)

    /// A rule contains no path patterns.
    case missingPathPatterns(ruleID: String)

    /// More than one loaded rule uses the same identifier.
    case duplicateRuleID(String)

    /// A path pattern is repeated in one rule set.
    case duplicatePathPattern(pattern: String, ruleID: String)

    /// A declared confidence value is not finite or is outside zero through one.
    case invalidConfidence(ruleID: String, value: Double)
}

extension RuleError: LocalizedError {
    /// A human-readable description of the rule failure.
    public var errorDescription: String? {
        switch self {
        case .unsupportedURL(let value):
            "The rule location is not a file URL: \(value)"
        case .fileReadFailed(let path):
            "Could not read the rule file: \(path)"
        case .directoryReadFailed(let path):
            "Could not read the rules directory: \(path)"
        case .bundledRulesUnavailable:
            "The bundled rules directory is unavailable."
        case .malformedJSON(let source):
            "The rule contains malformed JSON: \(source)"
        case .missingRequiredField(let field, let source):
            "The rule is missing required field '\(field)': \(source)"
        case .invalidFieldType(let field, let source):
            "The rule field '\(field)' has the wrong JSON type: \(source)"
        case .invalidEnumValue(let field, let value, let source):
            "The rule field '\(field)' contains unknown value '\(value)': \(source)"
        case .unsupportedSchemaVersion(let version, let ruleID):
            "Rule '\(ruleID)' uses unsupported schema version \(version)."
        case .emptyRequiredField(let field, let ruleID):
            "Rule '\(ruleID)' has an empty required field '\(field)'."
        case .missingPathPatterns(let ruleID):
            "Rule '\(ruleID)' must define at least one path pattern."
        case .duplicateRuleID(let id):
            "More than one rule uses identifier '\(id)'."
        case .duplicatePathPattern(let pattern, let ruleID):
            "Rule '\(ruleID)' repeats path pattern '\(pattern)'."
        case .invalidConfidence(let ruleID, let value):
            "Rule '\(ruleID)' has invalid confidence \(value)."
        }
    }
}

extension RuleError {
    var diagnosticCode: RuleDiagnosticCode {
        switch self {
        case .unsupportedURL:
            .unsupportedURL
        case .fileReadFailed:
            .fileReadFailed
        case .directoryReadFailed:
            .directoryReadFailed
        case .bundledRulesUnavailable:
            .bundledRulesUnavailable
        case .malformedJSON:
            .malformedJSON
        case .missingRequiredField:
            .missingRequiredField
        case .invalidFieldType:
            .invalidFieldType
        case .invalidEnumValue:
            .invalidEnumValue
        case .unsupportedSchemaVersion:
            .unsupportedSchemaVersion
        case .emptyRequiredField:
            .emptyRequiredField
        case .missingPathPatterns:
            .missingPathPatterns
        case .duplicateRuleID:
            .duplicateRuleIdentifier
        case .duplicatePathPattern:
            .duplicatePathPattern
        case .invalidConfidence:
            .invalidConfidence
        }
    }

    var ruleIdentifier: String? {
        switch self {
        case .unsupportedSchemaVersion(_, let ruleID),
            .emptyRequiredField(_, let ruleID),
            .missingPathPatterns(let ruleID),
            .duplicatePathPattern(_, let ruleID),
            .invalidConfidence(let ruleID, _):
            ruleID
        case .duplicateRuleID(let ruleID):
            ruleID
        case .unsupportedURL,
            .fileReadFailed,
            .directoryReadFailed,
            .bundledRulesUnavailable,
            .malformedJSON,
            .missingRequiredField,
            .invalidFieldType,
            .invalidEnumValue:
            nil
        }
    }
}
