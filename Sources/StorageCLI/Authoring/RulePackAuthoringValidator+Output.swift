import StorageCore

extension RulePackAuthoringValidator {
    func makeSummary(
        registryLoad: RuleFixtureRegistryLoadResult,
        fixtureLoad: RuleFixtureLoadResult,
        fixtureReport: RuleFixtureRunReport,
        packRules: [Rule],
        diagnostics: [RuleAuthoringDiagnosticOutput]
    ) -> RuleAuthoringSummaryOutput {
        let manifest = registryLoad.pack?.manifest
        return RuleAuthoringSummaryOutput(
            packIdentifier: manifest?.id,
            packName: manifest?.name,
            packVersion: manifest?.version,
            status: diagnostics.contains { $0.severity == .error }
                ? "invalid"
                : registryLoad.pack?.status.rawValue ?? "invalid",
            ruleFiles: registryLoad.ruleFileCount,
            rules: packRules.count,
            patterns: packRules.reduce(into: 0) { $0 += $1.pathPatterns.count },
            fixtureFiles: fixtureLoad.files.count,
            fixtureCases: fixtureReport.fixtureCount,
            passed: fixtureReport.passed,
            failed: fixtureReport.failed,
            skipped: fixtureReport.skipped,
            errors: diagnostics.count { $0.severity == .error },
            warnings: diagnostics.count { $0.severity == .warning },
            information: diagnostics.count { $0.severity == .info }
        )
    }

    func ruleOutput(_ rule: Rule) -> RuleAuthoringRuleOutput {
        RuleAuthoringRuleOutput(
            identifier: rule.id,
            displayName: rule.displayName,
            application: rule.application,
            source: rule.source.rawValue,
            sourceIdentifier: rule.sourceIdentifier,
            patterns: rule.pathPatterns
        )
    }

    func unavailablePreview(path: String) -> RuleAuthoringPreviewOutput {
        RuleAuthoringPreviewOutput(
            path: path,
            winningRule: nil,
            matches: [],
            recommendation: nil,
            risk: nil,
            confidence: nil,
            provenance: nil,
            reason: "Rule Pack validation failed.",
            rationale: "Fix validation errors before previewing rule behavior."
        )
    }
}
