import Foundation
import StorageCore

/// Executes declarative rule fixtures through Owly's production rule and intelligence pipeline.
struct RuleFixtureRunner: Sendable {
    private let fixtureLoader = RuleFixtureLoader()
    private let registryLoader = RuleFixtureRegistryLoader()
    private let evaluator = RuleFixtureEvaluator()

    func run(
        at target: URL,
        currentOwlyVersion: String
    ) throws -> RuleFixtureRunReport {
        let target = target.standardizedFileURL
        let fixtureLoad = fixtureLoader.load(for: target)
        let registryLoad = try registryLoader.load(
            at: target,
            currentOwlyVersion: currentOwlyVersion
        )
        return try run(
            at: target,
            fixtureLoad: fixtureLoad,
            registryLoad: registryLoad
        )
    }

    /// Executes already-loaded fixtures and rules so authoring validation parses each input once.
    func run(
        at target: URL,
        fixtureLoad: RuleFixtureLoadResult,
        registryLoad: RuleFixtureRegistryLoadResult
    ) throws -> RuleFixtureRunReport {
        let target = target.standardizedFileURL
        let results = try fixtureLoad.fixtures.map { indexedFixture in
            try evaluator.evaluate(
                indexedFixture,
                validationDiagnostics: validationDiagnostics(
                    for: indexedFixture,
                    in: fixtureLoad.diagnostics
                ),
                registry: registryLoad.registry
            )
        }
        return RuleFixtureRunReport(
            target: target.path,
            ruleFileCount: registryLoad.ruleFileCount,
            loadedRuleCount: registryLoad.registry?.count ?? 0,
            fixtureFiles: fixtureLoad.files,
            fixtureCount: fixtureLoad.fixtures.count,
            results: results,
            diagnostics: registryLoad.diagnostics.map(fixtureDiagnostic)
                + fixtureLoad.diagnostics.filter { $0.fixtureIndex == nil }
        )
    }

    private func validationDiagnostics(
        for indexedFixture: IndexedRuleFixture,
        in diagnostics: [RuleFixtureDiagnostic]
    ) -> [RuleFixtureDiagnostic] {
        diagnostics.filter {
            $0.file == indexedFixture.file
                && $0.fixtureIndex == indexedFixture.index
        }
    }

    private func fixtureDiagnostic(
        _ diagnostic: CustomRuleDiagnostic
    ) -> RuleFixtureDiagnostic {
        RuleFixtureDiagnostic(
            file: URL(fileURLWithPath: diagnostic.file).lastPathComponent,
            fixtureIndex: nil,
            fixtureName: diagnostic.ruleIdentifier,
            path: nil,
            code: .ruleValidationFailed,
            message: "[\(diagnostic.code.rawValue)] \(diagnostic.reason)",
            expected: nil,
            actual: nil,
            severity: diagnostic.severity
        )
    }
}
