import Foundation
import StorageCore

struct RuleValidationOutputBuilder: Sendable {
    func build(
        from report: CustomRuleCollectionValidationReport
    ) -> RuleValidationCommandOutput {
        let diagnostics = report.diagnostics.map(diagnosticOutput)
        return RuleValidationCommandOutput(
            success: report.isValid,
            target: report.target,
            files: report.fileCount,
            rules: report.ruleCount,
            fileResults: report.files.map(fileOutput),
            errors: diagnostics.filter { $0.severity == .error },
            warnings: diagnostics.filter { $0.severity == .warning },
            information: diagnostics.filter { $0.severity == .info }
        )
    }

    private func fileOutput(
        _ file: CustomRuleFileValidation
    ) -> RuleValidationFileOutput {
        RuleValidationFileOutput(
            file: file.file,
            rules: file.ruleCount,
            valid: file.isValid,
            rule: file.ruleIdentifier,
            schemaVersion: file.schemaVersion,
            operation: file.operation,
            parent: file.parentIdentifier,
            inheritanceChain: file.inheritanceChain,
            overriddenFields: file.overriddenFields
        )
    }

    private func diagnosticOutput(
        _ diagnostic: CustomRuleDiagnostic
    ) -> RuleValidationDiagnosticOutput {
        RuleValidationDiagnosticOutput(
            file: URL(fileURLWithPath: diagnostic.file).lastPathComponent,
            line: diagnostic.line,
            rule: diagnostic.ruleIdentifier,
            severity: diagnostic.severity,
            code: diagnostic.code.rawValue,
            message: diagnostic.reason
        )
    }
}
