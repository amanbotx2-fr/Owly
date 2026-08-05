import StorageCore

/// Stable diagnostic codes emitted by the rule fixture harness.
enum RuleFixtureDiagnosticCode: String, Codable, CaseIterable, Hashable, Sendable {
    case fixtureDirectoryUnreadable = "fixture-directory-unreadable"
    case fixtureFileUnreadable = "fixture-file-unreadable"
    case malformedFixtureDocument = "malformed-fixture-document"
    case unsupportedSchemaVersion = "unsupported-schema-version"
    case invalidFixture = "invalid-fixture"
    case invalidExpectation = "invalid-expectation"
    case ruleValidationFailed = "rule-validation-failed"
    case expectedMatch = "expected-match"
    case expectedNoMatch = "expected-no-match"
    case winningRuleMismatch = "winning-rule-mismatch"
    case patternKindMismatch = "pattern-kind-mismatch"
    case categoryMismatch = "category-mismatch"
    case recommendationMismatch = "recommendation-mismatch"
    case riskMismatch = "risk-mismatch"
    case confidenceMismatch = "confidence-mismatch"
    case provenanceMismatch = "provenance-mismatch"
    case explanationMismatch = "explanation-mismatch"
}

/// One deterministic fixture parse, validation, or expectation diagnostic.
struct RuleFixtureDiagnostic: Equatable, Hashable, Sendable {
    let file: String
    let fixtureIndex: Int?
    let fixtureName: String?
    let path: String?
    let code: RuleFixtureDiagnosticCode
    let message: String
    let expected: String?
    let actual: String?

    let severity: CustomRuleDiagnosticSeverity

    init(
        file: String,
        fixtureIndex: Int?,
        fixtureName: String?,
        path: String?,
        code: RuleFixtureDiagnosticCode,
        message: String,
        expected: String?,
        actual: String?,
        severity: CustomRuleDiagnosticSeverity = .error
    ) {
        self.file = file
        self.fixtureIndex = fixtureIndex
        self.fixtureName = fixtureName
        self.path = path
        self.code = code
        self.message = message
        self.expected = expected
        self.actual = actual
        self.severity = severity
    }
}

/// A fixture paired with its stable source location.
struct IndexedRuleFixture: Sendable {
    let file: String
    let index: Int
    let fixture: RuleFixture
}

/// Parsed fixture inputs and deterministic file-level diagnostics.
struct RuleFixtureLoadResult: Sendable {
    let files: [String]
    let fixtures: [IndexedRuleFixture]
    let diagnostics: [RuleFixtureDiagnostic]
}
