import StorageCore

/// Versioned machine-readable output for the opt-in Rule Authoring Toolkit.
public struct RuleAuthoringCommandOutput: Codable, Equatable, Hashable, Sendable {
    /// Current toolkit output schema version.
    public static let currentSchemaVersion = 1

    /// Toolkit output schema version.
    public let schemaVersion: Int

    /// Stable command discriminator.
    public let command: String

    /// Authoring operation represented by this response.
    public let action: String

    /// Whether the requested operation completed without error diagnostics.
    public let success: Bool

    /// Standardized input or output target, when one was supplied.
    public let target: String?

    /// Whether the command intentionally avoided filesystem writes.
    public let dryRun: Bool

    /// Aggregate pack and validation statistics.
    public let summary: RuleAuthoringSummaryOutput?

    /// Generated artifacts in deterministic relative-path order.
    public let artifacts: [RuleAuthoringArtifactOutput]

    /// Rules supplied by the pack in runtime registry order.
    public let rules: [RuleAuthoringRuleOutput]

    /// Actionable diagnostics in deterministic order.
    public let diagnostics: [RuleAuthoringDiagnosticOutput]

    /// Fixture results in file and declaration order.
    public let fixtures: [RuleFixtureCaseOutput]

    /// Candidate-path previews in request order.
    public let previews: [RuleAuthoringPreviewOutput]

    init(
        action: String,
        success: Bool,
        target: String? = nil,
        dryRun: Bool = false,
        summary: RuleAuthoringSummaryOutput? = nil,
        artifacts: [RuleAuthoringArtifactOutput] = [],
        rules: [RuleAuthoringRuleOutput] = [],
        diagnostics: [RuleAuthoringDiagnosticOutput] = [],
        fixtures: [RuleFixtureCaseOutput] = [],
        previews: [RuleAuthoringPreviewOutput] = []
    ) {
        schemaVersion = Self.currentSchemaVersion
        command = "rule-authoring"
        self.action = action
        self.success = success
        self.target = target
        self.dryRun = dryRun
        self.summary = summary
        self.artifacts = artifacts
        self.rules = rules
        self.diagnostics = diagnostics
        self.fixtures = fixtures
        self.previews = previews
    }
}

/// Aggregate statistics for one Rule Pack authoring validation.
public struct RuleAuthoringSummaryOutput: Codable, Equatable, Hashable, Sendable {
    /// Pack identifier decoded from the manifest.
    public let packIdentifier: String?

    /// Human-readable pack name.
    public let packName: String?

    /// Pack semantic version.
    public let packVersion: String?

    /// Final production compatibility status.
    public let status: String

    /// Number of rule files accepted by the production loader.
    public let ruleFiles: Int

    /// Number of pack rules added to the immutable registry.
    public let rules: Int

    /// Number of compiled path patterns supplied by the pack.
    public let patterns: Int

    /// Number of fixture files discovered.
    public let fixtureFiles: Int

    /// Number of decoded fixture cases.
    public let fixtureCases: Int

    /// Number of passing fixture cases.
    public let passed: Int

    /// Number of failing fixture cases.
    public let failed: Int

    /// Number of skipped fixture cases.
    public let skipped: Int

    /// Number of error diagnostics.
    public let errors: Int

    /// Number of warning diagnostics.
    public let warnings: Int

    /// Number of informational diagnostics.
    public let information: Int
}

/// One generated toolkit artifact.
public struct RuleAuthoringArtifactOutput: Codable, Equatable, Hashable, Sendable {
    /// Relative or standardized artifact path.
    public let path: String

    /// Complete deterministic UTF-8 artifact content.
    public let content: String

    /// Whether the artifact was written during this invocation.
    public let written: Bool
}

/// One pack rule exposed for verbose diagnostics.
public struct RuleAuthoringRuleOutput: Codable, Equatable, Hashable, Sendable {
    /// Stable rule identifier.
    public let identifier: String

    /// Human-readable rule name.
    public let displayName: String

    /// Application named by the rule.
    public let application: String

    /// Rule provenance.
    public let source: String

    /// Supplying pack identifier.
    public let sourceIdentifier: String?

    /// Compiled source pattern strings in declaration order.
    public let patterns: [String]
}

/// One stable validation or authoring diagnostic.
public struct RuleAuthoringDiagnosticOutput: Codable, Equatable, Hashable, Sendable {
    /// Stable diagnostic code.
    public let code: String

    /// Error, warning, or info severity.
    public let severity: CustomRuleDiagnosticSeverity

    /// Associated file path.
    public let file: String

    /// Associated rule or fixture identifier.
    public let ruleIdentifier: String?

    /// One-based source line, when known.
    public let line: Int?

    /// Human-readable problem statement.
    public let message: String

    /// Concrete next step for the author.
    public let suggestion: String
}

/// Production match and explanation preview for one synthetic candidate path.
public struct RuleAuthoringPreviewOutput: Codable, Equatable, Hashable, Sendable {
    /// Candidate path evaluated entirely in memory.
    public let path: String

    /// Winning rule identifier, or `nil` when no rule matched.
    public let winningRule: String?

    /// All successful production matches in registry and pattern order.
    public let matches: [RuleAuthoringMatchOutput]

    /// Existing recommendation selected by the Intelligence Engine.
    public let recommendation: String?

    /// Existing rule-authored risk.
    public let risk: String?

    /// Existing rule-authored confidence.
    public let confidence: Double?

    /// Existing rule provenance.
    public let provenance: String?

    /// Existing rule-authored explanation reason.
    public let reason: String

    /// Existing rule-authored deletion or retention rationale.
    public let rationale: String
}

/// One successful compiled-pattern match considered by production precedence.
public struct RuleAuthoringMatchOutput: Codable, Equatable, Hashable, Sendable {
    /// Matching rule identifier.
    public let ruleIdentifier: String

    /// Zero-based pattern position in the compiled rule.
    public let patternIndex: Int

    /// Original compiled path pattern.
    public let pattern: String

    /// Exact or directory-prefix pattern kind.
    public let patternKind: String

    /// Whether production precedence selected this match.
    public let selected: Bool
}
