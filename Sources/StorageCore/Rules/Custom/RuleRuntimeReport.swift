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

    /// Installed Rule Pack startup details, when pack discovery was configured.
    public let packReport: PackRuntimeReport?

    /// Whether startup found custom files, applied operations, or produced diagnostics.
    public var hasCustomActivity: Bool {
        customRuleCount > 0
            || overrideCount > 0
            || disabledCount > 0
            || !loadedFiles.isEmpty
            || !diagnostics.isEmpty
    }

    /// Whether installed packs or user custom rules affected startup reporting.
    public var hasExternalActivity: Bool {
        hasCustomActivity || packReport?.hasActivity == true
    }

    /// Creates an immutable runtime registry report.
    public init(
        builtInRuleCount: Int,
        customRuleCount: Int,
        overrideCount: Int,
        disabledCount: Int,
        loadedFiles: [String],
        diagnostics: [CustomRuleDiagnostic],
        customRuleDirectory: String,
        packReport: PackRuntimeReport? = nil
    ) {
        self.builtInRuleCount = builtInRuleCount
        self.customRuleCount = customRuleCount
        self.overrideCount = overrideCount
        self.disabledCount = disabledCount
        self.loadedFiles = loadedFiles
        self.diagnostics = diagnostics
        self.customRuleDirectory = customRuleDirectory
        self.packReport = packReport
    }

    private enum CodingKeys: String, CodingKey {
        case builtInRuleCount
        case customRuleCount
        case overrideCount
        case disabledCount
        case loadedFiles
        case diagnostics
        case customRuleDirectory
        case packReport
    }

    /// Decodes reports emitted before Rule Pack metadata was introduced.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        builtInRuleCount = try container.decode(Int.self, forKey: .builtInRuleCount)
        customRuleCount = try container.decode(Int.self, forKey: .customRuleCount)
        overrideCount = try container.decode(Int.self, forKey: .overrideCount)
        disabledCount = try container.decode(Int.self, forKey: .disabledCount)
        loadedFiles = try container.decode([String].self, forKey: .loadedFiles)
        diagnostics = try container.decode([CustomRuleDiagnostic].self, forKey: .diagnostics)
        customRuleDirectory = try container.decode(String.self, forKey: .customRuleDirectory)
        packReport = try container.decodeIfPresent(PackRuntimeReport.self, forKey: .packReport)
    }

    /// Encodes the existing runtime fields and optional Rule Pack report.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(builtInRuleCount, forKey: .builtInRuleCount)
        try container.encode(customRuleCount, forKey: .customRuleCount)
        try container.encode(overrideCount, forKey: .overrideCount)
        try container.encode(disabledCount, forKey: .disabledCount)
        try container.encode(loadedFiles, forKey: .loadedFiles)
        try container.encode(diagnostics, forKey: .diagnostics)
        try container.encode(customRuleDirectory, forKey: .customRuleDirectory)
        try container.encodeIfPresent(packReport, forKey: .packReport)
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
