import StorageCore

/// Outcome of one declared fixture case.
enum RuleFixtureStatus: String, Codable, CaseIterable, Hashable, Sendable {
    case passed
    case failed
    case skipped
}

/// One evaluated or skipped fixture in declaration order.
struct RuleFixtureCaseResult: Equatable, Hashable, Sendable {
    let file: String
    let index: Int
    let name: String?
    let path: String
    let status: RuleFixtureStatus
    let winningRule: String?
    let diagnostics: [RuleFixtureDiagnostic]
    let skipReason: String?
}

/// Immutable result of loading one rule registry and executing its fixtures.
struct RuleFixtureRunReport: Sendable {
    let target: String
    let ruleFileCount: Int
    let loadedRuleCount: Int
    let fixtureFiles: [String]
    let fixtureCount: Int
    let results: [RuleFixtureCaseResult]
    let diagnostics: [RuleFixtureDiagnostic]

    var passed: Int {
        results.count { $0.status == .passed }
    }

    var failed: Int {
        results.count { $0.status == .failed }
    }

    var skipped: Int {
        results.count { $0.status == .skipped }
    }

    var success: Bool {
        failed == 0 && !diagnostics.contains { $0.severity == .error }
    }
}

/// Versioned machine-readable output for `validate-rules --run-tests`.
public struct RuleFixtureCommandOutput: Codable, Equatable, Hashable, Sendable {
    /// Current fixture-result schema version.
    public static let currentSchemaVersion = 1

    /// Fixture-result schema version.
    public let schemaVersion: Int

    /// Stable discriminator for the opt-in validation mode.
    public let command: String

    /// Whether rule validation and every runnable fixture succeeded.
    public let success: Bool

    /// Standardized rule or Rule Pack target path.
    public let target: String

    /// Number of supplied rule files.
    public let ruleFiles: Int

    /// Number of rules in the compiled runtime registry.
    public let loadedRules: Int

    /// Fixture filenames in deterministic discovery order.
    public let fixtureFiles: [String]

    /// Number of decoded fixture cases.
    public let fixtures: Int

    /// Number of passing fixtures.
    public let passed: Int

    /// Number of failing fixtures.
    public let failed: Int

    /// Number of explicitly or validation-skipped fixtures.
    public let skipped: Int

    /// Per-fixture results in file and declaration order.
    public let results: [RuleFixtureCaseOutput]

    /// File-level and rule-validation diagnostics.
    public let diagnostics: [RuleFixtureDiagnosticOutput]

    init(report: RuleFixtureRunReport) {
        schemaVersion = Self.currentSchemaVersion
        command = "validate-rules-tests"
        success = report.success
        target = report.target
        ruleFiles = report.ruleFileCount
        loadedRules = report.loadedRuleCount
        fixtureFiles = report.fixtureFiles
        fixtures = report.fixtureCount
        passed = report.passed
        failed = report.failed
        skipped = report.skipped
        results = report.results.map(RuleFixtureCaseOutput.init)
        diagnostics = report.diagnostics.map(RuleFixtureDiagnosticOutput.init)
    }
}

/// Stable machine-readable result for one fixture.
public struct RuleFixtureCaseOutput: Codable, Equatable, Hashable, Sendable {
    /// Fixture source filename.
    public let file: String

    /// Zero-based declaration index within the file.
    public let index: Int

    /// Optional fixture name.
    public let name: String?

    /// Synthetic candidate path.
    public let path: String

    /// Passed, failed, or skipped outcome.
    public let status: String

    /// Winning rule when the candidate matched.
    public let winningRule: String?

    /// Ordered mismatch or validation diagnostics.
    public let diagnostics: [RuleFixtureDiagnosticOutput]

    /// Explicit or validation skip reason.
    public let skipReason: String?

    init(result: RuleFixtureCaseResult) {
        file = result.file
        index = result.index
        name = result.name
        path = result.path
        status = result.status.rawValue
        winningRule = result.winningRule
        diagnostics = result.diagnostics.map(RuleFixtureDiagnosticOutput.init)
        skipReason = result.skipReason
    }
}

/// Stable machine-readable fixture diagnostic.
public struct RuleFixtureDiagnosticOutput: Codable, Equatable, Hashable, Sendable {
    /// Fixture source filename or rule source file.
    public let file: String

    /// Zero-based fixture declaration index, when applicable.
    public let fixtureIndex: Int?

    /// Optional fixture name.
    public let fixtureName: String?

    /// Candidate path, when applicable.
    public let path: String?

    /// Stable diagnostic code.
    public let code: String

    /// Diagnostic severity inherited from the production validation pipeline.
    public let severity: CustomRuleDiagnosticSeverity

    /// Actionable deterministic diagnostic text.
    public let message: String

    /// Expected value for a mismatch.
    public let expected: String?

    /// Actual value for a mismatch.
    public let actual: String?

    init(diagnostic: RuleFixtureDiagnostic) {
        file = diagnostic.file
        fixtureIndex = diagnostic.fixtureIndex
        fixtureName = diagnostic.fixtureName
        path = diagnostic.path
        code = diagnostic.code.rawValue
        severity = diagnostic.severity
        message = diagnostic.message
        expected = diagnostic.expected
        actual = diagnostic.actual
    }
}
