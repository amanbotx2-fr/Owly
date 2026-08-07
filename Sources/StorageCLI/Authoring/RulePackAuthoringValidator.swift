import Foundation
import StorageCore

/// Complete in-memory result of one Rule Pack authoring validation pass.
struct RulePackAuthoringValidationReport: Sendable {
    let target: String
    let dryRun: Bool
    let summary: RuleAuthoringSummaryOutput
    let rules: [RuleAuthoringRuleOutput]
    let diagnostics: [RuleAuthoringDiagnosticOutput]
    let fixtureReport: RuleFixtureRunReport?
    let previews: [RuleAuthoringPreviewOutput]

    var success: Bool {
        summary.errors == 0 && fixtureReport?.success != false
    }

    var output: RuleAuthoringCommandOutput {
        RuleAuthoringCommandOutput(
            action: "validate-pack",
            success: success,
            target: target,
            dryRun: dryRun,
            summary: summary,
            rules: rules,
            diagnostics: diagnostics,
            fixtures: fixtureReport?.results.map(RuleFixtureCaseOutput.init) ?? [],
            previews: previews
        )
    }
}

/// Reuses production pack, fixture, matching, precedence, and explanation components.
struct RulePackAuthoringValidator: Sendable {
    private let registryLoader = RuleFixtureRegistryLoader()
    private let fixtureLoader = RuleFixtureLoader()
    private let fixtureRunner = RuleFixtureRunner()
    private let previewEngine = RuleAuthoringPreviewEngine()

    func validate(
        at target: URL,
        candidates: [String] = [],
        dryRun: Bool,
        currentOwlyVersion: String
    ) throws -> RulePackAuthoringValidationReport {
        let target = target.standardizedFileURL
        let fixtureLoad = fixtureLoader.load(for: target)
        let registryLoad = try registryLoader.load(
            at: target,
            currentOwlyVersion: currentOwlyVersion
        )
        let fixtureReport = try fixtureRunner.run(
            at: target,
            fixtureLoad: fixtureLoad,
            registryLoad: registryLoad
        )
        let packRules = rules(from: registryLoad)
        let diagnostics = try validationDiagnostics(
            target: target,
            registryLoad: registryLoad,
            fixtureLoad: fixtureLoad,
            fixtureReport: fixtureReport,
            packRules: packRules
        )

        let previews = try candidates.map { path in
            guard let registry = registryLoad.registry else {
                return unavailablePreview(path: path)
            }
            return try previewEngine.preview(path: path, registry: registry)
        }
        let summary = makeSummary(
            registryLoad: registryLoad,
            fixtureLoad: fixtureLoad,
            fixtureReport: fixtureReport,
            packRules: packRules,
            diagnostics: diagnostics
        )
        return RulePackAuthoringValidationReport(
            target: target.path,
            dryRun: dryRun,
            summary: summary,
            rules: packRules.map(ruleOutput),
            diagnostics: diagnostics,
            fixtureReport: fixtureReport,
            previews: previews
        )
    }

    private func validationDiagnostics(
        target: URL,
        registryLoad: RuleFixtureRegistryLoadResult,
        fixtureLoad: RuleFixtureLoadResult,
        fixtureReport: RuleFixtureRunReport,
        packRules: [Rule]
    ) throws -> [RuleAuthoringDiagnosticOutput] {
        var diagnostics = registryLoad.diagnostics.map(authoringDiagnostic)
        diagnostics += packStructureDiagnostics(
            target: target,
            registryLoad: registryLoad,
            fixtureLoad: fixtureLoad
        )
        diagnostics += fixtureDiagnostics(
            fixtureLoad: fixtureLoad,
            fixtureReport: fixtureReport,
            registry: registryLoad.registry
        )
        diagnostics += try precedenceDiagnostics(
            for: packRules,
            registry: registryLoad.registry,
            target: target
        )
        return sorted(diagnostics)
    }

    private func rules(
        from load: RuleFixtureRegistryLoadResult
    ) -> [Rule] {
        guard let registry = load.registry else {
            return []
        }
        return Array(registry.rules.dropFirst(load.baseRuleCount))
    }

    private func packStructureDiagnostics(
        target: URL,
        registryLoad: RuleFixtureRegistryLoadResult,
        fixtureLoad: RuleFixtureLoadResult
    ) -> [RuleAuthoringDiagnosticOutput] {
        var diagnostics: [RuleAuthoringDiagnosticOutput] = []
        let isEmptyCompatiblePack =
            registryLoad.pack?.status == .compatible
            && registryLoad.pack?.ruleCount == 0
        if registryLoad.pack == nil {
            diagnostics.append(
                diagnostic(
                    code: "missing-manifest",
                    severity: .error,
                    file: target.appendingPathComponent("manifest.json").path,
                    ruleIdentifier: nil,
                    message: "The validation target is not a Rule Pack directory.",
                    suggestion: "Add a schema-version-1 manifest.json at the pack root."
                )
            )
        } else if isEmptyCompatiblePack {
            diagnostics.append(
                diagnostic(
                    code: "empty-pack",
                    severity: .error,
                    file: target.path,
                    ruleIdentifier: registryLoad.pack?.manifest?.id,
                    message: "The Rule Pack does not provide any active rules.",
                    suggestion: "Add at least one valid .json, .yaml, or .yml rule in rules/."
                )
            )
        }
        if fixtureLoad.files.isEmpty {
            diagnostics.append(
                diagnostic(
                    code: "missing-fixtures",
                    severity: .warning,
                    file: target.appendingPathComponent("fixtures").path,
                    ruleIdentifier: registryLoad.pack?.manifest?.id,
                    message: "The Rule Pack does not contain behavior fixtures.",
                    suggestion: "Add at least one schema-version-1 fixture file in fixtures/."
                )
            )
        }
        return diagnostics
    }

    private func fixtureDiagnostics(
        fixtureLoad: RuleFixtureLoadResult,
        fixtureReport: RuleFixtureRunReport,
        registry: RuleRegistry?
    ) -> [RuleAuthoringDiagnosticOutput] {
        var diagnostics = fixtureLoad.diagnostics.map(authoringDiagnostic)
        if let registry {
            diagnostics.append(
                contentsOf: fixtureLoad.fixtures.compactMap { indexedFixture in
                    guard
                        let expected = indexedFixture.fixture.expect.winningRule,
                        registry.rule(forIdentifier: expected) == nil
                    else {
                        return nil
                    }
                    return diagnostic(
                        code: "invalid-fixture-reference",
                        severity: .error,
                        file: indexedFixture.file,
                        ruleIdentifier: expected,
                        line: nil,
                        message:
                            "Fixture \(indexedFixture.index) references unavailable rule "
                            + "'\(expected)'.",
                        suggestion: "Use an identifier present in the merged production registry."
                    )
                }
            )
        }
        for result in fixtureReport.results {
            diagnostics.append(
                contentsOf: result.diagnostics
                    .filter { !fixtureLoad.diagnostics.contains($0) }
                    .map(authoringDiagnostic)
            )
        }
        return diagnostics
    }

    private func precedenceDiagnostics(
        for rules: [Rule],
        registry: RuleRegistry?,
        target: URL
    ) throws -> [RuleAuthoringDiagnosticOutput] {
        guard let registry else {
            return []
        }
        var diagnostics: [RuleAuthoringDiagnosticOutput] = []
        for rule in rules {
            var canWin = false
            for pattern in rule.pathPatterns {
                let preview = try previewEngine.preview(path: pattern, registry: registry)
                canWin = canWin || preview.winningRule == rule.id
                if preview.matches.count > 1 {
                    let competitors = preview.matches
                        .map(\.ruleIdentifier)
                        .filter { $0 != preview.winningRule }
                        .uniqued()
                        .joined(separator: ", ")
                    diagnostics.append(
                        diagnostic(
                            code: "precedence-conflict",
                            severity: .info,
                            file: target.path,
                            ruleIdentifier: rule.id,
                            message:
                                "Pattern '\(pattern)' overlaps other rules; production precedence "
                                + "selects '\(preview.winningRule ?? "no-match")'.",
                            suggestion:
                                competitors.isEmpty
                                ? "Review multiple matching patterns declared by this rule."
                                : "Review overlap with: \(competitors)."
                        )
                    )
                }
            }
            if !canWin {
                diagnostics.append(
                    diagnostic(
                        code: "unreachable-rule",
                        severity: .warning,
                        file: target.path,
                        ruleIdentifier: rule.id,
                        message: "The rule cannot win precedence for any declared pattern.",
                        suggestion: "Narrow its patterns or remove the higher-precedence conflict."
                    )
                )
            }
        }
        return diagnostics
    }

}
