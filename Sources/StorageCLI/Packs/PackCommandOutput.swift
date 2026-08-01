import StorageCore

/// Versioned machine-readable output produced by `owly packs`.
public struct PackCommandOutput: Codable, Equatable, Hashable, Sendable {
    /// The current packs-output schema version.
    public static let currentSchemaVersion = 1

    /// The output schema version.
    public let schemaVersion: Int

    /// The stable command discriminator.
    public let command: String

    /// The installed-pack directory inspected during startup.
    public let packsDirectory: String

    /// The Owly version used for pack compatibility checks.
    public let currentOwlyVersion: String

    /// The number of discovered pack directories.
    public let installedPacks: Int

    /// The number of compatible packs activated at startup.
    public let compatiblePacks: Int

    /// The number of active rules supplied by compatible packs.
    public let packRules: Int

    /// Discovered packs in deterministic directory order.
    public let packs: [InstalledPackOutput]

    /// Collection-level pack discovery diagnostics.
    public let diagnostics: [PackDiagnosticOutput]

    /// Creates a stable version-one packs payload.
    public init(
        packsDirectory: String,
        currentOwlyVersion: String,
        installedPacks: Int,
        compatiblePacks: Int,
        packRules: Int,
        packs: [InstalledPackOutput],
        diagnostics: [PackDiagnosticOutput]
    ) {
        schemaVersion = Self.currentSchemaVersion
        command = "packs"
        self.packsDirectory = packsDirectory
        self.currentOwlyVersion = currentOwlyVersion
        self.installedPacks = installedPacks
        self.compatiblePacks = compatiblePacks
        self.packRules = packRules
        self.packs = packs
        self.diagnostics = diagnostics
    }
}

/// Machine-readable metadata and startup status for one installed Rule Pack.
public struct InstalledPackOutput: Codable, Equatable, Hashable, Sendable {
    /// The installed directory name.
    public let directory: String

    /// The stable manifest identifier, when a manifest was decoded.
    public let id: String?

    /// The human-readable manifest name, when available.
    public let name: String?

    /// The pack content version, when available.
    public let version: String?

    /// The pack description, when available.
    public let description: String?

    /// The declared pack author, when available.
    public let author: String?

    /// The declared pack license, when available.
    public let license: String?

    /// The declared pack homepage, when available.
    public let homepage: String?

    /// The minimum compatible Owly version, when available.
    public let minimumOwlyVersion: String?

    /// The number of active rules supplied by the pack.
    public let rules: Int

    /// The pack's deterministic startup status.
    public let status: PackRuntimeStatus

    /// Activated rule filenames in deterministic order.
    public let loadedFiles: [String]

    /// Manifest and rule diagnostics for the pack.
    public let diagnostics: [PackDiagnosticOutput]
}

/// Machine-readable Rule Pack diagnostic.
public struct PackDiagnosticOutput: Codable, Equatable, Hashable, Sendable {
    /// The source file or directory associated with the diagnostic.
    public let file: String

    /// The pack or rule identifier associated with the diagnostic.
    public let identifier: String?

    /// The diagnostic severity.
    public let severity: CustomRuleDiagnosticSeverity

    /// The stable diagnostic code.
    public let code: String

    /// A deterministic human-readable explanation.
    public let message: String

    /// The one-based YAML source line, when available.
    public let line: Int?
}
