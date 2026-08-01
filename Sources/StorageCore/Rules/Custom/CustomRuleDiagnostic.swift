/// Severity levels emitted by custom-rule validation.
public enum CustomRuleDiagnosticSeverity: String, Codable, CaseIterable, Hashable, Sendable {
    /// A validation failure that prevents the affected rule from loading.
    case error

    /// A nonfatal concern that should be reviewed by the rule author.
    case warning

    /// Supplemental validation information.
    case info
}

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

    /// A document contains a field that is not part of the supported schema.
    case unsupportedField = "unsupported-field"

    /// A directly supplied validation file has an unsupported extension or type.
    case unsupportedFile = "unsupported-file"

    /// An installed pack directory does not contain `manifest.json`.
    case missingPackManifest = "missing-pack-manifest"

    /// An installed pack manifest cannot be decoded.
    case malformedPackManifest = "malformed-pack-manifest"

    /// An installed pack uses an unsupported manifest schema version.
    case unsupportedPackSchemaVersion = "unsupported-pack-schema-version"

    /// An installed pack manifest contains invalid metadata.
    case invalidPackManifest = "invalid-pack-manifest"

    /// More than one installed pack declares the same identifier.
    case duplicatePackIdentifier = "duplicate-pack-identifier"

    /// An installed pack requires a newer Owly release.
    case incompatiblePackVersion = "incompatible-pack-version"

    /// An installed pack does not contain its required rules directory.
    case missingPackRulesDirectory = "missing-pack-rules-directory"

    /// A manifest contains a field unknown to the current schema.
    case unsupportedManifestField = "unsupported-manifest-field"

    /// A pack document attempts a user-only override or disable operation.
    case invalidPackOperation = "invalid-pack-operation"
}

/// One nonfatal failure encountered while loading a custom rule document.
public struct CustomRuleDiagnostic: Codable, Equatable, Error, Hashable, Sendable {
    /// The stable failure category.
    public let code: CustomRuleDiagnosticCode

    /// The diagnostic severity used to determine validation success.
    public let severity: CustomRuleDiagnosticSeverity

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
        severity: CustomRuleDiagnosticSeverity = .error,
        file: String,
        ruleIdentifier: String? = nil,
        reason: String,
        line: Int? = nil
    ) {
        self.code = code
        self.severity = severity
        self.file = file
        self.ruleIdentifier = ruleIdentifier
        self.reason = reason
        self.line = line
    }
}
