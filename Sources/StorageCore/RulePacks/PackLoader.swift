import Foundation

/// Discovers, validates, and merges installable Rule Packs over Owly's built-in rules.
///
/// Every pack is atomic: any error rejects that pack, while independent compatible packs
/// continue loading. Parsing and filesystem access occur only during initialization.
public struct PackLoader: Sendable {
    private let discovery = PackDiscovery()

    /// Creates the production Rule Pack loader.
    public init() {}

    /// Returns the conventional installed-pack directory beneath a user's home directory.
    public static func defaultDirectory(homeDirectory: URL) -> URL {
        homeDirectory
            .appendingPathComponent(".local", isDirectory: true)
            .appendingPathComponent("share", isDirectory: true)
            .appendingPathComponent("owly", isDirectory: true)
            .appendingPathComponent("packs", isDirectory: true)
    }

    /// Loads compatible packs over the supplied base rules in deterministic directory order.
    public func load(
        baseRules: [Rule],
        from directory: URL,
        currentOwlyVersion: String
    ) -> PackLoadResult {
        let directory = directory.standardizedFileURL
        let packDirectories: [URL]
        do {
            packDirectories = try discovery.discover(in: directory)
        } catch {
            return discoveryFailure(
                baseRules: baseRules,
                directory: directory,
                currentOwlyVersion: currentOwlyVersion
            )
        }

        var rules = baseRules
        var packs: [InstalledRulePack] = []
        var packIdentifiers: Set<String> = []
        packs.reserveCapacity(packDirectories.count)

        for packDirectory in packDirectories {
            let loaded = PackDirectoryLoader().load(
                at: packDirectory,
                baseRules: rules,
                currentOwlyVersion: currentOwlyVersion,
                existingPackIdentifiers: packIdentifiers
            )
            packs.append(loaded.pack)
            if let identifier = loaded.pack.manifest?.id {
                packIdentifiers.insert(identifier)
            }
            if loaded.pack.status == .compatible {
                rules = loaded.rules
            }
        }

        return PackLoadResult(
            rules: rules,
            report: PackRuntimeReport(
                packsDirectory: directory.path,
                currentOwlyVersion: currentOwlyVersion,
                packs: packs
            )
        )
    }

    private func discoveryFailure(
        baseRules: [Rule],
        directory: URL,
        currentOwlyVersion: String
    ) -> PackLoadResult {
        let diagnostic = CustomRuleDiagnostic(
            code: .directoryReadFailed,
            file: directory.path,
            reason: "The installed Rule Pack directory could not be read."
        )
        return PackLoadResult(
            rules: baseRules,
            report: PackRuntimeReport(
                packsDirectory: directory.path,
                currentOwlyVersion: currentOwlyVersion,
                packs: [],
                diagnostics: [diagnostic]
            )
        )
    }
}
