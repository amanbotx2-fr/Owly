/// Stable categories used by rule-loading and validation diagnostics.
public enum RuleDiagnosticCode: String, CaseIterable, Equatable, Hashable, Sendable {
    /// A supplied URL cannot be loaded as a rule resource.
    case unsupportedURL = "unsupported-url"

    /// A rule file could not be read.
    case fileReadFailed = "file-read-failed"

    /// A rules directory could not be discovered.
    case directoryReadFailed = "directory-read-failed"

    /// Bundled rules could not be located.
    case bundledRulesUnavailable = "bundled-rules-unavailable"

    /// JSON decoding failed.
    case malformedJSON = "malformed-json"

    /// A required JSON field is absent.
    case missingRequiredField = "missing-required-field"

    /// A JSON value has the wrong type.
    case invalidFieldType = "invalid-field-type"

    /// A JSON enum value is not supported.
    case invalidEnumValue = "invalid-enum-value"

    /// A rule uses an unsupported schema version.
    case unsupportedSchemaVersion = "unsupported-schema-version"

    /// A required value is empty.
    case emptyRequiredField = "empty-required-field"

    /// A version-two metadata field is absent.
    case missingMetadata = "missing-metadata"

    /// A rule has no matchable paths.
    case missingPathPatterns = "missing-path-patterns"

    /// A rule identifier is duplicated.
    case duplicateRuleIdentifier = "duplicate-rule-identifier"

    /// A path pattern is duplicated.
    case duplicatePathPattern = "duplicate-path-pattern"

    /// A path pattern is malformed or unsupported.
    case malformedPathPattern = "malformed-path-pattern"

    /// A confidence value is invalid.
    case invalidConfidence = "invalid-confidence"

    /// A priority is outside the supported range.
    case invalidPriority = "invalid-priority"

    /// A macOS version string is malformed.
    case invalidMacOSVersion = "invalid-macos-version"

    /// The declared macOS version range is reversed.
    case invalidMacOSVersionRange = "invalid-macos-version-range"
}

/// The typed cause of a rule diagnostic.
public enum RuleDiagnosticReason: Equatable, Sendable {
    /// Discovery or JSON loading failed.
    case loading(RuleError)

    /// Schema-version-two metadata or pattern validation failed.
    case validation(RuleValidationIssue)
}

/// One actionable rule-loading or validation failure.
public struct RuleDiagnostic: Equatable, Sendable {
    /// The stable diagnostic category.
    public let code: RuleDiagnosticCode

    /// The resource associated with the failure, when known.
    public let source: String?

    /// The rule identifier associated with the failure, when known.
    public let ruleIdentifier: String?

    /// The underlying strongly typed diagnostic cause.
    public let reason: RuleDiagnosticReason

    /// A deterministic human-readable explanation.
    public var message: String {
        switch reason {
        case .loading(let error):
            error.errorDescription ?? "The rule could not be loaded."
        case .validation(let issue):
            issue.errorDescription ?? "The rule could not be validated."
        }
    }

    init(
        error: RuleError,
        source: String? = nil,
        ruleIdentifier: String? = nil
    ) {
        code = error.diagnosticCode
        self.source = source
        self.ruleIdentifier = ruleIdentifier ?? error.ruleIdentifier
        reason = .loading(error)
    }

    init(
        issue: RuleValidationIssue,
        source: String? = nil,
        ruleIdentifier: String? = nil
    ) {
        code = issue.diagnosticCode
        self.source = source
        self.ruleIdentifier = ruleIdentifier ?? issue.ruleIdentifier
        reason = .validation(issue)
    }

    init(
        reason: RuleDiagnosticReason,
        source: String? = nil,
        ruleIdentifier: String? = nil
    ) {
        switch reason {
        case .loading(let error):
            self.init(
                error: error,
                source: source,
                ruleIdentifier: ruleIdentifier
            )
        case .validation(let issue):
            self.init(
                issue: issue,
                source: source,
                ruleIdentifier: ruleIdentifier
            )
        }
    }
}

/// Aggregate validation output for a discovered rule collection.
public struct RuleValidationReport: Equatable, Sendable {
    /// The number of JSON files considered.
    public let discoveredFileCount: Int

    /// The number of files decoded into rule documents.
    public let decodedRuleCount: Int

    /// The number of decoded rules with no associated validation failure.
    public let validRuleCount: Int

    /// Deterministically ordered diagnostics.
    public let diagnostics: [RuleDiagnostic]

    /// Whether discovery, decoding, and validation completed without failures.
    public var isValid: Bool {
        diagnostics.isEmpty
    }

    /// Creates an immutable aggregate validation report.
    public init(
        discoveredFileCount: Int,
        decodedRuleCount: Int,
        validRuleCount: Int,
        diagnostics: [RuleDiagnostic]
    ) {
        self.discoveredFileCount = discoveredFileCount
        self.decodedRuleCount = decodedRuleCount
        self.validRuleCount = validRuleCount
        self.diagnostics = diagnostics
    }
}
