import Foundation

/// Operations supported by one declarative custom-rule document.
public enum CustomRuleValidationOperation: String, Codable, CaseIterable, Hashable, Sendable {
    /// Introduces a standalone rule.
    case add

    /// Introduces a new rule that inherits another rule.
    case inherit

    /// Replaces explicitly selected fields of a built-in rule.
    case override

    /// Removes a built-in rule from the runtime registry.
    case disable
}

/// Validation details for one discovered custom-rule file.
public struct CustomRuleFileValidation: Codable, Equatable, Hashable, Sendable {
    /// The discovered filename.
    public let file: String

    /// The standardized source path.
    public let path: String

    /// The number of rule documents parsed from the file.
    public let ruleCount: Int

    /// Whether the file has no error-severity diagnostics.
    public let isValid: Bool

    /// The declared identifier, when parsing reached the document schema.
    public let ruleIdentifier: String?

    /// The effective schema version, when available.
    public let schemaVersion: Int?

    /// The parsed custom-rule operation, when validation reached that stage.
    public let operation: CustomRuleValidationOperation?

    /// The resolved or requested parent identifier, when applicable.
    public let parentIdentifier: String?

    /// The deterministic inheritance chain beginning with this rule.
    public let inheritanceChain: [String]

    /// Explicit fields selected by an override document.
    public let overriddenFields: [String]

    /// Creates immutable per-file validation details.
    public init(
        file: String,
        path: String,
        ruleCount: Int,
        isValid: Bool,
        ruleIdentifier: String?,
        schemaVersion: Int?,
        operation: CustomRuleValidationOperation?,
        parentIdentifier: String?,
        inheritanceChain: [String],
        overriddenFields: [String]
    ) {
        self.file = file
        self.path = path
        self.ruleCount = ruleCount
        self.isValid = isValid
        self.ruleIdentifier = ruleIdentifier
        self.schemaVersion = schemaVersion
        self.operation = operation
        self.parentIdentifier = parentIdentifier
        self.inheritanceChain = inheritanceChain
        self.overriddenFields = overriddenFields
    }
}

/// Deterministic validation output for one custom-rule file or directory.
public struct CustomRuleCollectionValidationReport: Codable, Equatable, Hashable, Sendable {
    /// The standardized input path.
    public let target: String

    /// Per-file results in deterministic discovery order.
    public let files: [CustomRuleFileValidation]

    /// Diagnostics sorted by file, rule identifier, line, and severity.
    public let diagnostics: [CustomRuleDiagnostic]

    /// Number of files considered.
    public var fileCount: Int {
        files.count
    }

    /// Number of documents successfully parsed as custom rules.
    public var ruleCount: Int {
        files.reduce(0) { $0 + $1.ruleCount }
    }

    /// Number of error-severity diagnostics.
    public var errorCount: Int {
        diagnostics.count { $0.severity == .error }
    }

    /// Number of warning-severity diagnostics.
    public var warningCount: Int {
        diagnostics.count { $0.severity == .warning }
    }

    /// Number of informational diagnostics.
    public var infoCount: Int {
        diagnostics.count { $0.severity == .info }
    }

    /// Whether validation completed without error-severity diagnostics.
    public var isValid: Bool {
        errorCount == 0
    }

    /// Creates an immutable report and normalizes diagnostic ordering.
    public init(
        target: String,
        files: [CustomRuleFileValidation],
        diagnostics: [CustomRuleDiagnostic]
    ) {
        self.target = target
        self.files = files
        self.diagnostics = diagnostics.sorted(by: Self.diagnosticPrecedes)
    }

    private static func diagnosticPrecedes(
        _ first: CustomRuleDiagnostic,
        _ second: CustomRuleDiagnostic
    ) -> Bool {
        let firstKey = DiagnosticSortKey(first)
        let secondKey = DiagnosticSortKey(second)
        return firstKey < secondKey
    }
}

private struct DiagnosticSortKey: Comparable {
    let file: String
    let ruleIdentifier: String
    let line: Int
    let severity: Int
    let code: String

    init(_ diagnostic: CustomRuleDiagnostic) {
        file = diagnostic.file
        ruleIdentifier = diagnostic.ruleIdentifier ?? ""
        line = diagnostic.line ?? .max
        severity =
            switch diagnostic.severity {
            case .error: 0
            case .warning: 1
            case .info: 2
            }
        code = diagnostic.code.rawValue
    }

    static func < (first: DiagnosticSortKey, second: DiagnosticSortKey) -> Bool {
        if first.file != second.file {
            return first.file < second.file
        }
        if first.ruleIdentifier != second.ruleIdentifier {
            return first.ruleIdentifier < second.ruleIdentifier
        }
        if first.line != second.line {
            return first.line < second.line
        }
        if first.severity != second.severity {
            return first.severity < second.severity
        }
        return first.code < second.code
    }
}

/// Fatal input failures that prevent a requested validation target from being read.
public enum CustomRuleValidationInputError: Error, Equatable, Sendable {
    /// The requested validation target does not exist.
    case notFound(path: String)

    /// The requested validation target cannot be read.
    case unreadable(path: String)
}
