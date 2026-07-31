/// Immutable startup statistics and diagnostics for Owly's runtime rule registry.
public struct RuleRuntimeReport: Codable, Equatable, Hashable, Sendable {
    /// The number of rules bundled with Owly before custom operations are applied.
    public let builtInRuleCount: Int

    /// The number of successfully added user-defined rules.
    public let customRuleCount: Int

    /// The number of successfully applied built-in overrides.
    public let overrideCount: Int

    /// The number of successfully disabled built-in rules.
    public let disabledCount: Int

    /// Successfully applied custom documents in deterministic discovery order.
    public let loadedFiles: [String]

    /// Nonfatal custom-rule failures in deterministic discovery order.
    public let diagnostics: [CustomRuleDiagnostic]

    /// The custom rule directory inspected during startup.
    public let customRuleDirectory: String

    /// Whether startup found custom files, applied operations, or produced diagnostics.
    public var hasCustomActivity: Bool {
        customRuleCount > 0
            || overrideCount > 0
            || disabledCount > 0
            || !loadedFiles.isEmpty
            || !diagnostics.isEmpty
    }

    /// Creates an immutable runtime registry report.
    public init(
        builtInRuleCount: Int,
        customRuleCount: Int,
        overrideCount: Int,
        disabledCount: Int,
        loadedFiles: [String],
        diagnostics: [CustomRuleDiagnostic],
        customRuleDirectory: String
    ) {
        self.builtInRuleCount = builtInRuleCount
        self.customRuleCount = customRuleCount
        self.overrideCount = overrideCount
        self.disabledCount = disabledCount
        self.loadedFiles = loadedFiles
        self.diagnostics = diagnostics
        self.customRuleDirectory = customRuleDirectory
    }
}

/// A compiled registry and its nonfatal custom-loading report.
public struct RuleRuntime: Sendable {
    /// The immutable registry consumed directly by the existing rule engine.
    public let registry: RuleRegistry

    /// Startup statistics and validation diagnostics.
    public let report: RuleRuntimeReport

    /// Creates an immutable runtime registry result.
    public init(registry: RuleRegistry, report: RuleRuntimeReport) {
        self.registry = registry
        self.report = report
    }
}
