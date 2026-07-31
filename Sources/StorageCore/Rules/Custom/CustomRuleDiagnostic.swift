/// Stable categories reported while loading user-defined rules.
public enum CustomRuleDiagnosticCode: String, Codable, CaseIterable, Hashable, Sendable {
    /// A custom rule directory could not be read.
    case directoryReadFailed = "directory-read-failed"

    /// A discovered custom rule file could not be read.
    case fileReadFailed = "file-read-failed"

    /// A JSON or YAML document is malformed.
    case malformedDocument = "malformed-document"

    /// A document uses an unsupported custom-rule schema version.
    case unsupportedSchemaVersion = "unsupported-schema-version"

    /// More than one custom rule declares the same identifier.
    case duplicateIdentifier = "duplicate-identifier"

    /// More than one document overrides the same rule.
    case duplicateOverride = "duplicate-override"

    /// An inheritance chain contains a cycle.
    case circularInheritance = "circular-inheritance"

    /// An override or inherited rule references an unavailable parent.
    case missingParent = "missing-parent"

    /// A recommendation is not supported.
    case invalidRecommendation = "invalid-recommendation"

    /// A confidence value is outside the supported range.
    case invalidConfidence = "invalid-confidence"

    /// A path pattern is malformed or unsupported.
    case malformedPattern = "malformed-pattern"

    /// A required field is missing or empty.
    case missingRequiredField = "missing-required-field"

    /// A category is not supported by the current schema.
    case invalidCategory = "invalid-category"

    /// A declared risk value is not supported.
    case invalidRisk = "invalid-risk"

    /// A priority is outside the supported range.
    case invalidPriority = "invalid-priority"

    /// A document combines incompatible custom-rule operations.
    case invalidOperation = "invalid-operation"

    /// A path pattern conflicts with another active rule.
    case duplicatePattern = "duplicate-pattern"
}

/// One nonfatal failure encountered while loading a custom rule document.
public struct CustomRuleDiagnostic: Codable, Equatable, Error, Hashable, Sendable {
    /// The stable failure category.
    public let code: CustomRuleDiagnosticCode

    /// The custom rule file associated with the failure.
    public let file: String

    /// The rule identifier associated with the failure, when available.
    public let ruleIdentifier: String?

    /// A deterministic description suitable for terminal diagnostics.
    public let reason: String

    /// The one-based source line, when supplied by the parser.
    public let line: Int?

    /// Creates an immutable custom-rule diagnostic.
    public init(
        code: CustomRuleDiagnosticCode,
        file: String,
        ruleIdentifier: String? = nil,
        reason: String,
        line: Int? = nil
    ) {
        self.code = code
        self.file = file
        self.ruleIdentifier = ruleIdentifier
        self.reason = reason
        self.line = line
    }
}
