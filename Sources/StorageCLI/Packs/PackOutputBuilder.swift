import Foundation
import StorageCore

struct PackOutputBuilder: Sendable {
    func build(from report: PackRuntimeReport) -> PackCommandOutput {
        PackCommandOutput(
            packsDirectory: report.packsDirectory,
            currentOwlyVersion: report.currentOwlyVersion,
            installedPacks: report.installedPackCount,
            compatiblePacks: report.compatiblePackCount,
            packRules: report.packRuleCount,
            packs: report.packs.map(packOutput),
            diagnostics: report.diagnostics.map(diagnosticOutput)
        )
    }

    private func packOutput(_ pack: InstalledRulePack) -> InstalledPackOutput {
        InstalledPackOutput(
            directory: pack.directoryName,
            id: pack.manifest?.id,
            name: pack.manifest?.name,
            version: pack.manifest?.version,
            description: pack.manifest?.description,
            author: pack.manifest?.author,
            license: pack.manifest?.license,
            homepage: pack.manifest?.homepage,
            minimumOwlyVersion: pack.manifest?.minimumOwlyVersion,
            rules: pack.ruleCount,
            status: pack.status,
            loadedFiles: pack.loadedFiles,
            diagnostics: pack.diagnostics.map(diagnosticOutput)
        )
    }

    private func diagnosticOutput(
        _ diagnostic: CustomRuleDiagnostic
    ) -> PackDiagnosticOutput {
        PackDiagnosticOutput(
            file: URL(fileURLWithPath: diagnostic.file).lastPathComponent,
            identifier: diagnostic.ruleIdentifier,
            severity: diagnostic.severity,
            code: diagnostic.code.rawValue,
            message: diagnostic.reason,
            line: diagnostic.line
        )
    }
}
