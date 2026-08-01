/// Runtime status assigned to one discovered Rule Pack.
public enum PackRuntimeStatus: String, Codable, CaseIterable, Hashable, Sendable {
    /// The pack was validated and its rules were loaded.
    case compatible

    /// The pack requires a newer Owly version and was not loaded.
    case incompatible

    /// The pack failed manifest or rule validation and was not loaded.
    case invalid
}

/// Immutable startup information for one discovered Rule Pack directory.
public struct InstalledRulePack: Codable, Equatable, Hashable, Sendable {
    /// The installed directory name used for deterministic loading order.
    public let directoryName: String

    /// The standardized full path of the installed directory.
    public let directoryPath: String

    /// Decoded manifest metadata, when the manifest was readable and well formed.
    public let manifest: PackManifest?

    /// The number of rules activated from this pack.
    public let ruleCount: Int

    /// Activated rule filenames in deterministic order.
    public let loadedFiles: [String]

    /// The final runtime status of the pack.
    public let status: PackRuntimeStatus

    /// Ordered manifest and rule diagnostics for this pack.
    public let diagnostics: [CustomRuleDiagnostic]

    /// Creates immutable pack startup information.
    public init(
        directoryName: String,
        directoryPath: String,
        manifest: PackManifest?,
        ruleCount: Int,
        loadedFiles: [String],
        status: PackRuntimeStatus,
        diagnostics: [CustomRuleDiagnostic]
    ) {
        self.directoryName = directoryName
        self.directoryPath = directoryPath
        self.manifest = manifest
        self.ruleCount = ruleCount
        self.loadedFiles = loadedFiles
        self.status = status
        self.diagnostics = diagnostics
    }
}

/// Immutable startup report for the complete installed Rule Pack collection.
public struct PackRuntimeReport: Codable, Equatable, Hashable, Sendable {
    /// The installed-pack directory inspected during startup.
    public let packsDirectory: String

    /// The Owly version used for compatibility checks.
    public let currentOwlyVersion: String

    /// Every discovered pack in deterministic directory order.
    public let packs: [InstalledRulePack]

    /// Collection-level discovery diagnostics.
    public let diagnostics: [CustomRuleDiagnostic]

    /// The number of discovered pack directories.
    public var installedPackCount: Int {
        packs.count
    }

    /// The number of compatible packs whose valid rule collections were activated.
    public var compatiblePackCount: Int {
        packs.lazy.filter { $0.status == .compatible }.count
    }

    /// The number of active rules supplied by compatible packs.
    public var packRuleCount: Int {
        packs.reduce(into: 0) { $0 += $1.ruleCount }
    }

    /// Whether startup discovered packs or pack-level diagnostics.
    public var hasActivity: Bool {
        !packs.isEmpty || !diagnostics.isEmpty
    }

    /// Creates an immutable pack runtime report.
    public init(
        packsDirectory: String,
        currentOwlyVersion: String,
        packs: [InstalledRulePack],
        diagnostics: [CustomRuleDiagnostic] = []
    ) {
        self.packsDirectory = packsDirectory
        self.currentOwlyVersion = currentOwlyVersion
        self.packs = packs
        self.diagnostics = diagnostics
    }
}

/// Domain rules plus the report produced by one pack-loading pass.
public struct PackLoadResult: Sendable {
    /// Built-in and compatible pack rules in deterministic runtime order.
    public let rules: [Rule]

    /// Pack discovery and validation results.
    public let report: PackRuntimeReport

    /// Creates an immutable pack-loading result.
    public init(rules: [Rule], report: PackRuntimeReport) {
        self.rules = rules
        self.report = report
    }
}
