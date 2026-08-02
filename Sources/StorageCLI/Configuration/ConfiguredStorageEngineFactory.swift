import Foundation
import StorageCore

/// Composes optional rule sources once at CLI startup using existing production loaders.
struct ConfiguredStorageEngineFactory: Sendable {
    func make(
        configuration: OwlyConfiguration,
        homeDirectory: URL,
        customRulesDirectory: URL? = nil,
        rulePacksDirectory: URL? = nil
    ) -> CLIStorageEngine {
        let sources = configuration.ruleSources
        guard !sources.packsEnabled || !sources.customRulesEnabled else {
            return CLIStorageEngine(storageEngine: StorageEngine())
        }

        do {
            let builtInRules = try RuleLoader().loadBundledRules()
            let customDirectory =
                customRulesDirectory
                ?? CustomRuleLoader.defaultDirectory(homeDirectory: homeDirectory)
            let packsDirectory =
                rulePacksDirectory
                ?? PackLoader.defaultDirectory(homeDirectory: homeDirectory)
            let packResult = loadPacks(
                builtInRules,
                enabled: sources.packsEnabled,
                directory: packsDirectory
            )
            let runtime = try loadCustomRules(
                baseRules: packResult.rules,
                builtInRuleCount: builtInRules.count,
                enabled: sources.customRulesEnabled,
                directory: customDirectory,
                packReport: packResult.report
            )
            return CLIStorageEngine(
                storageEngine: StorageEngine(
                    configuration: StorageEngineConfiguration(
                        ruleSource: .provided(runtime.registry.rules)
                    )
                ),
                runtimeReport: runtime.report
            )
        } catch {
            return CLIStorageEngine(storageEngine: StorageEngine())
        }
    }
}

private extension ConfiguredStorageEngineFactory {
    func loadPacks(
        _ builtInRules: [Rule],
        enabled: Bool,
        directory: URL
    ) -> PackLoadResult {
        guard enabled else {
            return PackLoadResult(
                rules: builtInRules,
                report: PackRuntimeReport(
                    packsDirectory: directory.path,
                    currentOwlyVersion: OwlyCLI.version,
                    packs: []
                )
            )
        }
        return PackLoader().load(
            baseRules: builtInRules,
            from: directory,
            currentOwlyVersion: OwlyCLI.version
        )
    }

    func loadCustomRules(
        baseRules: [Rule],
        builtInRuleCount: Int,
        enabled: Bool,
        directory: URL,
        packReport: PackRuntimeReport
    ) throws -> RuleRuntime {
        guard enabled else {
            return RuleRuntime(
                registry: try RuleRegistry(rules: baseRules),
                report: RuleRuntimeReport(
                    builtInRuleCount: builtInRuleCount,
                    customRuleCount: 0,
                    overrideCount: 0,
                    disabledCount: 0,
                    loadedFiles: [],
                    diagnostics: [],
                    customRuleDirectory: directory.path,
                    packReport: packReport
                )
            )
        }
        let loaded = CustomRuleLoader().load(
            builtInRegistry: try RuleRegistry(rules: baseRules),
            from: directory
        )
        return RuleRuntime(
            registry: loaded.registry,
            report: RuleRuntimeReport(
                builtInRuleCount: builtInRuleCount,
                customRuleCount: loaded.report.customRuleCount,
                overrideCount: loaded.report.overrideCount,
                disabledCount: loaded.report.disabledCount,
                loadedFiles: loaded.report.loadedFiles,
                diagnostics: loaded.report.diagnostics,
                customRuleDirectory: directory.path,
                packReport: packReport
            )
        )
    }
}
