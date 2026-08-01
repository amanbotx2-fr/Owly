import Foundation

struct PackDirectoryLoader {
    private let validator = PackValidator()
    private let customRuleDiscovery = CustomRuleDiscovery()
    private let customRuleLoader = CustomRuleLoader()
    private let merger = CustomRuleMerger()

    func load(
        at directory: URL,
        baseRules: [Rule],
        currentOwlyVersion: String,
        existingPackIdentifiers: Set<String>
    ) -> LoadedPack {
        let manifestURL = directory.appendingPathComponent("manifest.json")
        let manifestResult = decodeManifest(at: manifestURL, packDirectory: directory)
        guard let manifest = manifestResult.manifest else {
            return rejectedPack(
                directory: directory,
                manifest: nil,
                diagnostics: manifestResult.diagnostics
            )
        }

        let diagnostics = manifestDiagnostics(
            manifest,
            file: manifestURL,
            currentOwlyVersion: currentOwlyVersion,
            existingPackIdentifiers: existingPackIdentifiers
        )
        guard !hasErrors(diagnostics) else {
            return rejectedPack(
                directory: directory,
                manifest: manifest,
                diagnostics: diagnostics
            )
        }
        return loadRules(
            for: manifest,
            directory: directory,
            baseRules: baseRules,
            initialDiagnostics: diagnostics
        )
    }

    private func manifestDiagnostics(
        _ manifest: PackManifest,
        file: URL,
        currentOwlyVersion: String,
        existingPackIdentifiers: Set<String>
    ) -> [CustomRuleDiagnostic] {
        var diagnostics = validator.validate(
            manifest,
            file: file.path,
            currentOwlyVersion: currentOwlyVersion
        )
        if existingPackIdentifiers.contains(manifest.id) {
            diagnostics.append(
                CustomRuleDiagnostic(
                    code: .duplicatePackIdentifier,
                    file: file.path,
                    ruleIdentifier: manifest.id,
                    reason: "Rule Pack identifier '\(manifest.id)' is already installed."
                )
            )
        }
        return diagnostics
    }
}

private extension PackDirectoryLoader {
    private func loadRules(
        for manifest: PackManifest,
        directory: URL,
        baseRules: [Rule],
        initialDiagnostics: [CustomRuleDiagnostic]
    ) -> LoadedPack {
        let rulesDirectory = directory.appendingPathComponent("rules", isDirectory: true)
        guard isDirectory(rulesDirectory) else {
            return missingRulesDirectory(
                rulesDirectory,
                packDirectory: directory,
                manifest: manifest,
                diagnostics: initialDiagnostics
            )
        }

        let files: [URL]
        do {
            files = try customRuleDiscovery.discover(in: rulesDirectory)
        } catch {
            var diagnostics = initialDiagnostics
            diagnostics.append(
                CustomRuleDiagnostic(
                    code: .directoryReadFailed,
                    file: rulesDirectory.path,
                    ruleIdentifier: manifest.id,
                    reason: "Rule Pack rules directory could not be read."
                )
            )
            return rejectedPack(
                directory: directory,
                manifest: manifest,
                diagnostics: diagnostics
            )
        }
        return evaluateRules(
            files,
            manifest: manifest,
            directory: directory,
            baseRules: baseRules,
            initialDiagnostics: initialDiagnostics
        )
    }

    private func evaluateRules(
        _ files: [URL],
        manifest: PackManifest,
        directory: URL,
        baseRules: [Rule],
        initialDiagnostics: [CustomRuleDiagnostic]
    ) -> LoadedPack {
        let documents = customRuleLoader.loadDocuments(files)
        var diagnostics = initialDiagnostics + documents.diagnostics
        let packDocuments = validPackDocuments(
            documents.validDocuments,
            diagnostics: &diagnostics
        )
        let evaluation = merger.evaluate(
            builtInRules: baseRules,
            documents: packDocuments,
            diagnostics: diagnostics,
            policy: .rulePack(identifier: manifest.id)
        )
        guard !hasErrors(evaluation.diagnostics) else {
            return rejectedPack(
                directory: directory,
                manifest: manifest,
                diagnostics: evaluation.diagnostics
            )
        }

        let loadedFiles = packDocuments.compactMap { document -> String? in
            guard evaluation.successfulFiles.contains(document.parsed.filePath) else {
                return nil
            }
            return document.parsed.fileURL.lastPathComponent
        }
        return LoadedPack(
            rules: evaluation.rules,
            pack: InstalledRulePack(
                directoryName: directory.lastPathComponent,
                directoryPath: directory.standardizedFileURL.path,
                manifest: manifest,
                ruleCount: evaluation.customRuleCount,
                loadedFiles: loadedFiles,
                status: .compatible,
                diagnostics: evaluation.diagnostics
            )
        )
    }

    private func decodeManifest(
        at file: URL,
        packDirectory: URL
    ) -> ManifestResult {
        guard FileManager.default.fileExists(atPath: file.path) else {
            return ManifestResult(
                manifest: nil,
                diagnostics: [
                    CustomRuleDiagnostic(
                        code: .missingPackManifest,
                        file: file.path,
                        reason:
                            "Rule Pack directory '\(packDirectory.lastPathComponent)' "
                            + "is missing manifest.json."
                    )
                ]
            )
        }

        do {
            let data = try Data(contentsOf: file)
            return ManifestResult(
                manifest: try JSONDecoder().decode(PackManifest.self, from: data),
                diagnostics: []
            )
        } catch {
            return ManifestResult(
                manifest: nil,
                diagnostics: [
                    CustomRuleDiagnostic(
                        code: .malformedPackManifest,
                        file: file.path,
                        reason: "Rule Pack manifest is malformed or missing required fields."
                    )
                ]
            )
        }
    }

    private func validPackDocuments(
        _ documents: [ValidatedCustomRuleDocument],
        diagnostics: inout [CustomRuleDiagnostic]
    ) -> [ValidatedCustomRuleDocument] {
        documents.filter { document in
            switch document.operation {
            case .add, .inherited:
                return true
            case .override, .disable:
                diagnostics.append(
                    CustomRuleDiagnostic(
                        code: .invalidPackOperation,
                        file: document.parsed.filePath,
                        ruleIdentifier: document.parsed.document.targetIdentifier,
                        reason:
                            "Rule Packs may add or inherit rules; user overrides and disables "
                            + "belong in the custom-rule directory."
                    )
                )
                return false
            }
        }
    }

    private func missingRulesDirectory(
        _ rulesDirectory: URL,
        packDirectory: URL,
        manifest: PackManifest,
        diagnostics: [CustomRuleDiagnostic]
    ) -> LoadedPack {
        var diagnostics = diagnostics
        diagnostics.append(
            CustomRuleDiagnostic(
                code: .missingPackRulesDirectory,
                file: rulesDirectory.path,
                ruleIdentifier: manifest.id,
                reason: "Rule Pack is missing its required rules directory."
            )
        )
        return rejectedPack(
            directory: packDirectory,
            manifest: manifest,
            diagnostics: diagnostics
        )
    }

    private func rejectedPack(
        directory: URL,
        manifest: PackManifest?,
        diagnostics: [CustomRuleDiagnostic]
    ) -> LoadedPack {
        let status: PackRuntimeStatus =
            diagnostics.contains {
                $0.code == .incompatiblePackVersion
            } ? .incompatible : .invalid
        return LoadedPack(
            rules: [],
            pack: InstalledRulePack(
                directoryName: directory.lastPathComponent,
                directoryPath: directory.standardizedFileURL.path,
                manifest: manifest,
                ruleCount: 0,
                loadedFiles: [],
                status: status,
                diagnostics: diagnostics
            )
        )
    }

    private func hasErrors(_ diagnostics: [CustomRuleDiagnostic]) -> Bool {
        diagnostics.contains { $0.severity == .error }
    }

    private func isDirectory(_ url: URL) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
            && isDirectory.boolValue
    }
}

private struct ManifestResult {
    let manifest: PackManifest?
    let diagnostics: [CustomRuleDiagnostic]
}

struct LoadedPack {
    let rules: [Rule]
    let pack: InstalledRulePack
}
