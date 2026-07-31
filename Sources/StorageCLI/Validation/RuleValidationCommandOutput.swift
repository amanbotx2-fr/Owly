import StorageCore

/// Versioned machine-readable output produced by `owly validate-rules`.
public struct RuleValidationCommandOutput: Codable, Equatable, Hashable, Sendable {
    /// The current validation-output schema version.
    public static let currentSchemaVersion = 1

    /// The schema version used by this payload.
    public let schemaVersion: Int

    /// The stable command discriminator.
    public let command: String

    /// Whether validation completed without error-severity diagnostics.
    public let success: Bool

    /// The standardized validation target path.
    public let target: String

    /// Number of supported rule files considered.
    public let files: Int

    /// Number of rule documents successfully parsed.
    public let rules: Int

    /// Per-file validation results in deterministic order.
    public let fileResults: [RuleValidationFileOutput]

    /// Error-severity diagnostics.
    public let errors: [RuleValidationDiagnosticOutput]

    /// Warning-severity diagnostics.
    public let warnings: [RuleValidationDiagnosticOutput]

    /// Informational diagnostics.
    public let information: [RuleValidationDiagnosticOutput]

    /// Creates stable version-one validation output.
    public init(
        success: Bool,
        target: String,
        files: Int,
        rules: Int,
        fileResults: [RuleValidationFileOutput],
        errors: [RuleValidationDiagnosticOutput],
        warnings: [RuleValidationDiagnosticOutput],
        information: [RuleValidationDiagnosticOutput]
    ) {
        schemaVersion = Self.currentSchemaVersion
        command = "validate-rules"
        self.success = success
        self.target = target
        self.files = files
        self.rules = rules
        self.fileResults = fileResults
        self.errors = errors
        self.warnings = warnings
        self.information = information
    }
}

/// Stable machine-readable output for one rule file.
public struct RuleValidationFileOutput: Codable, Equatable, Hashable, Sendable {
    /// The source filename.
    public let file: String

    /// Number of parsed rule documents.
    public let rules: Int

    /// Whether the file has no error-severity diagnostics.
    public let valid: Bool

    /// Rule identifier, when available.
    public let rule: String?

    /// Effective schema version, when available.
    public let schemaVersion: Int?

    /// Parsed operation, when available.
    public let operation: CustomRuleValidationOperation?

    /// Resolved or requested parent identifier, when applicable.
    public let parent: String?

    /// Deterministic inheritance chain.
    public let inheritanceChain: [String]

    /// Explicitly overridden fields.
    public let overriddenFields: [String]
}

/// Stable machine-readable representation of one validation diagnostic.
public struct RuleValidationDiagnosticOutput: Codable, Equatable, Hashable, Sendable {
    /// The source filename.
    public let file: String

    /// One-based source line, when available.
    public let line: Int?

    /// Associated rule identifier, when available.
    public let rule: String?

    /// Diagnostic severity.
    public let severity: CustomRuleDiagnosticSeverity

    /// Stable diagnostic code.
    public let code: String

    /// Deterministic human-readable explanation.
    public let message: String
}
