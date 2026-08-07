import Foundation

/// Package-scoped rule-loading result used by the rule fixture harness.
package struct RuleFixtureRegistryLoadResult: Sendable {
    /// The immutable, compiled production registry when validation succeeded.
    package let registry: RuleRegistry?

    /// Number of rule files supplied by the validation target.
    package let ruleFileCount: Int

    /// Production validation and merge diagnostics in deterministic order.
    package let diagnostics: [CustomRuleDiagnostic]

    /// Number of bundled rules present before the validation target was merged.
    package let baseRuleCount: Int

    /// Single-pack metadata when the target is one Rule Pack directory.
    package let pack: InstalledRulePack?

    /// Whether the supplied rule collection produced a runnable registry.
    package var isValid: Bool {
        registry != nil && !diagnostics.contains { $0.severity == .error }
    }
}

/// Loads one fixture target through Owly's production parser, validator, merger, and compiler.
///
/// The loader performs rule-resource reads only. It never scans candidate paths and compiles the
/// resulting runtime registry exactly once.
package struct RuleFixtureRegistryLoader: Sendable {
    /// Creates the package-scoped fixture registry loader.
    package init() {}

    /// Loads a custom-rule file, custom-rule directory, Rule Pack, or pack fixture suite.
    package func load(
        at target: URL,
        currentOwlyVersion: String
    ) throws -> RuleFixtureRegistryLoadResult {
        let target = target.standardizedFileURL
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: target.path, isDirectory: &isDirectory) else {
            throw CustomRuleValidationInputError.notFound(path: target.path)
        }

        let builtInRules = try RuleLoader().loadBundledRules()
        if isDirectory.boolValue {
            if isRulePack(target) {
                return try loadRulePack(
                    at: target,
                    builtInRules: builtInRules,
                    currentOwlyVersion: currentOwlyVersion
                )
            }
            if let packsDirectory = rulePackCollectionDirectory(in: target) {
                return try loadRulePackCollection(
                    at: packsDirectory,
                    target: target,
                    builtInRules: builtInRules,
                    currentOwlyVersion: currentOwlyVersion
                )
            }
        }

        return try loadCustomRules(
            at: target,
            isDirectory: isDirectory.boolValue,
            builtInRules: builtInRules
        )
    }

    private func loadCustomRules(
        at target: URL,
        isDirectory: Bool,
        builtInRules: [Rule]
    ) throws -> RuleFixtureRegistryLoadResult {
        let files: [URL]
        if isDirectory {
            do {
                files = try CustomRuleDiscovery().discover(in: target)
            } catch {
                throw CustomRuleValidationInputError.unreadable(path: target.path)
            }
        } else {
            guard FileManager.default.isReadableFile(atPath: target.path) else {
                throw CustomRuleValidationInputError.unreadable(path: target.path)
            }
            guard ["json", "yaml", "yml"].contains(target.pathExtension.lowercased()) else {
                let diagnostic = CustomRuleDiagnostic(
                    code: .unsupportedFile,
                    file: target.path,
                    reason: "Only .json, .yaml, and .yml custom-rule files are supported."
                )
                return RuleFixtureRegistryLoadResult(
                    registry: nil,
                    ruleFileCount: 1,
                    diagnostics: sortedDiagnostics([diagnostic], target: target),
                    baseRuleCount: builtInRules.count,
                    pack: nil
                )
            }
            files = [target]
        }

        let documents = CustomRuleLoader().loadDocuments(files)
        let evaluation = CustomRuleMerger().evaluate(
            builtInRules: builtInRules,
            documents: documents.validDocuments,
            diagnostics: documents.diagnostics
        )
        let diagnostics = sortedDiagnostics(evaluation.diagnostics, target: target)
        guard !diagnostics.contains(where: { $0.severity == .error }) else {
            return RuleFixtureRegistryLoadResult(
                registry: nil,
                ruleFileCount: files.count,
                diagnostics: diagnostics,
                baseRuleCount: builtInRules.count,
                pack: nil
            )
        }

        return RuleFixtureRegistryLoadResult(
            registry: try RuleRegistry(rules: evaluation.rules),
            ruleFileCount: files.count,
            diagnostics: diagnostics,
            baseRuleCount: builtInRules.count,
            pack: nil
        )
    }

    private func loadRulePack(
        at target: URL,
        builtInRules: [Rule],
        currentOwlyVersion: String
    ) throws -> RuleFixtureRegistryLoadResult {
        let loaded = PackDirectoryLoader().load(
            at: target,
            baseRules: builtInRules,
            currentOwlyVersion: currentOwlyVersion,
            existingPackIdentifiers: []
        )
        let diagnostics = sortedDiagnostics(loaded.pack.diagnostics, target: target)
        guard
            loaded.pack.status == .compatible,
            !diagnostics.contains(where: { $0.severity == .error })
        else {
            return RuleFixtureRegistryLoadResult(
                registry: nil,
                ruleFileCount: loaded.pack.loadedFiles.count,
                diagnostics: diagnostics,
                baseRuleCount: builtInRules.count,
                pack: loaded.pack
            )
        }

        return RuleFixtureRegistryLoadResult(
            registry: try RuleRegistry(rules: loaded.rules),
            ruleFileCount: loaded.pack.loadedFiles.count,
            diagnostics: diagnostics,
            baseRuleCount: builtInRules.count,
            pack: loaded.pack
        )
    }

    private func loadRulePackCollection(
        at packsDirectory: URL,
        target: URL,
        builtInRules: [Rule],
        currentOwlyVersion: String
    ) throws -> RuleFixtureRegistryLoadResult {
        let loaded = PackLoader().load(
            baseRules: builtInRules,
            from: packsDirectory,
            currentOwlyVersion: currentOwlyVersion
        )
        let packDiagnostics = loaded.report.packs.flatMap(\.diagnostics)
        let diagnostics = sortedDiagnostics(
            loaded.report.diagnostics + packDiagnostics,
            target: target
        )
        let ruleFileCount = loaded.report.packs.reduce(into: 0) { count, pack in
            count += pack.loadedFiles.count
        }
        guard !diagnostics.contains(where: { $0.severity == .error }) else {
            return RuleFixtureRegistryLoadResult(
                registry: nil,
                ruleFileCount: ruleFileCount,
                diagnostics: diagnostics,
                baseRuleCount: builtInRules.count,
                pack: nil
            )
        }

        return RuleFixtureRegistryLoadResult(
            registry: try RuleRegistry(rules: loaded.rules),
            ruleFileCount: ruleFileCount,
            diagnostics: diagnostics,
            baseRuleCount: builtInRules.count,
            pack: nil
        )
    }

    private func isRulePack(_ directory: URL) -> Bool {
        FileManager.default.fileExists(
            atPath: directory.appendingPathComponent("manifest.json").path
        )
    }

    private func rulePackCollectionDirectory(in directory: URL) -> URL? {
        let packsDirectory = directory.appendingPathComponent("packs", isDirectory: true)
        var isDirectory: ObjCBool = false
        guard
            FileManager.default.fileExists(
                atPath: packsDirectory.path,
                isDirectory: &isDirectory
            ),
            isDirectory.boolValue
        else {
            return nil
        }
        return packsDirectory
    }

    private func sortedDiagnostics(
        _ diagnostics: [CustomRuleDiagnostic],
        target: URL
    ) -> [CustomRuleDiagnostic] {
        CustomRuleCollectionValidationReport(
            target: target.path,
            files: [],
            diagnostics: diagnostics
        ).diagnostics
    }
}
