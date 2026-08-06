import Foundation
import XCTest

@testable import StorageCore

// swiftlint:disable type_body_length
final class PackLoaderTests: XCTestCase {
    func testLoadsValidPackWithRuleProvenanceAndManifestWarning() throws {
        let directory = try PackTestDirectory()
        try directory.createPack(
            directory: "ai",
            id: "owly-rules-ai",
            name: "AI & Machine Learning",
            extraManifestField: "\"futureField\": true",
            rules: [
                ("ollama.yaml", packRule(id: "ollama_models", path: "~/.ollama/models/"))
            ]
        )

        let result = PackLoader().load(
            baseRules: [],
            from: directory.url,
            currentOwlyVersion: "1.0.0"
        )
        let rule = try XCTUnwrap(result.rules.first)
        let pack = try XCTUnwrap(result.report.packs.first)

        XCTAssertEqual(rule.id, "ollama_models")
        XCTAssertEqual(rule.source, .rulePack)
        XCTAssertEqual(rule.sourceIdentifier, "owly-rules-ai")
        XCTAssertEqual(pack.status, .compatible)
        XCTAssertEqual(pack.ruleCount, 1)
        XCTAssertEqual(pack.loadedFiles, ["ollama.yaml"])
        XCTAssertEqual(pack.diagnostics.map(\.code), [.unsupportedManifestField])
        XCTAssertEqual(pack.diagnostics.first?.severity, .warning)
    }

    func testMissingAndMalformedManifestsAreIsolated() throws {
        let directory = try PackTestDirectory()
        let missing = directory.url.appendingPathComponent("10-missing", isDirectory: true)
        try FileManager.default.createDirectory(at: missing, withIntermediateDirectories: true)
        let malformed = directory.url.appendingPathComponent("20-malformed", isDirectory: true)
        try FileManager.default.createDirectory(at: malformed, withIntermediateDirectories: true)
        try directory.write("{not-json", to: malformed.appendingPathComponent("manifest.json"))
        try directory.createPack(
            directory: "30-valid",
            id: "owly-rules-valid",
            rules: [("valid.yaml", packRule(id: "valid_cache", path: "/valid/cache"))]
        )

        let result = PackLoader().load(
            baseRules: [],
            from: directory.url,
            currentOwlyVersion: "1.0.0"
        )

        XCTAssertEqual(
            result.report.packs.map(\.directoryName),
            [
                "10-missing", "20-malformed", "30-valid",
            ])
        XCTAssertEqual(result.report.packs.map(\.status), [.invalid, .invalid, .compatible])
        XCTAssertEqual(result.rules.map(\.id), ["valid_cache"])
        XCTAssertEqual(result.report.packs[0].diagnostics.first?.code, .missingPackManifest)
        XCTAssertEqual(result.report.packs[1].diagnostics.first?.code, .malformedPackManifest)
    }

    func testIncompatiblePackIsRejectedWithoutStoppingCompatiblePack() throws {
        let directory = try PackTestDirectory()
        try directory.createPack(
            directory: "10-future",
            id: "owly-rules-future",
            minimumOwlyVersion: "2.3.0",
            rules: [("future.yaml", packRule(id: "future", path: "/future"))]
        )
        try directory.createPack(
            directory: "20-current",
            id: "owly-rules-current",
            rules: [("current.yaml", packRule(id: "current", path: "/current"))]
        )

        let result = PackLoader().load(
            baseRules: [],
            from: directory.url,
            currentOwlyVersion: "2.0.0"
        )

        XCTAssertEqual(result.report.packs.map(\.status), [.incompatible, .compatible])
        XCTAssertEqual(result.rules.map(\.id), ["current"])
        XCTAssertTrue(
            result.report.packs[0].diagnostics.contains {
                $0.code == .incompatiblePackVersion
            }
        )
    }

    func testDuplicatePackIdentifierAndRuleConflictAreAtomic() throws {
        let directory = try PackTestDirectory()
        try directory.createPack(
            directory: "10-first",
            id: "owly-rules-duplicate",
            rules: [("first.yaml", packRule(id: "first", path: "/first"))]
        )
        try directory.createPack(
            directory: "20-second",
            id: "owly-rules-duplicate",
            rules: [("second.yaml", packRule(id: "second", path: "/second"))]
        )
        try directory.createPack(
            directory: "30-conflict",
            id: "owly-rules-conflict",
            rules: [("conflict.yaml", packRule(id: "built-in", path: "/conflict"))]
        )
        let builtIn = makeBuiltInRule()

        let result = PackLoader().load(
            baseRules: [builtIn],
            from: directory.url,
            currentOwlyVersion: "1.0.0"
        )

        XCTAssertEqual(result.rules.map(\.id), ["built-in", "first"])
        XCTAssertEqual(result.report.packs.map(\.status), [.compatible, .invalid, .invalid])
        XCTAssertEqual(result.report.packRuleCount, 1)
        XCTAssertEqual(result.report.packs[1].diagnostics.last?.code, .duplicatePackIdentifier)
        XCTAssertEqual(result.report.packs[2].diagnostics.last?.code, .duplicateIdentifier)
    }

    func testIncompatiblePackIdentifierIsReservedForDeterministicConflictReporting() throws {
        let directory = try PackTestDirectory()
        try directory.createPack(
            directory: "10-incompatible",
            id: "owly-rules-shared",
            minimumOwlyVersion: "3.0.0",
            rules: [("future.yaml", packRule(id: "future", path: "/future"))]
        )
        try directory.createPack(
            directory: "20-compatible",
            id: "owly-rules-shared",
            rules: [("current.yaml", packRule(id: "current", path: "/current"))]
        )

        let result = PackLoader().load(
            baseRules: [],
            from: directory.url,
            currentOwlyVersion: "2.1.0"
        )

        XCTAssertEqual(result.report.packs.map(\.status), [.incompatible, .invalid])
        XCTAssertTrue(result.rules.isEmpty)
        XCTAssertEqual(
            result.report.packs[1].diagnostics.last?.code,
            .duplicatePackIdentifier
        )
    }

    func testDuplicatePathRejectsOnlyConflictingPackAndLaterPackStillLoads() throws {
        let directory = try PackTestDirectory()
        try directory.createPack(
            directory: "10-first",
            id: "owly-rules-first",
            rules: [("first.yaml", packRule(id: "first", path: "/shared/cache"))]
        )
        try directory.createPack(
            directory: "20-conflict",
            id: "owly-rules-conflict",
            rules: [("conflict.yaml", packRule(id: "conflict", path: "/shared/cache"))]
        )
        try directory.createPack(
            directory: "30-independent",
            id: "owly-rules-independent",
            rules: [("independent.yaml", packRule(id: "independent", path: "/independent"))]
        )

        let result = PackLoader().load(
            baseRules: [],
            from: directory.url,
            currentOwlyVersion: "2.1.0"
        )

        XCTAssertEqual(result.report.packs.map(\.status), [.compatible, .invalid, .compatible])
        XCTAssertEqual(result.rules.map(\.id), ["first", "independent"])
        XCTAssertTrue(
            result.report.packs[1].diagnostics.contains { $0.code == .duplicatePattern }
        )
    }

    func testEmptyAndMultiplePacksPreserveDirectoryAndRuleFileOrder() throws {
        let directory = try PackTestDirectory()
        try directory.createPack(directory: "20-empty", id: "owly-rules-empty")
        try directory.createPack(
            directory: "10-tools",
            id: "owly-rules-tools",
            rules: [
                ("20-zeta.yaml", packRule(id: "zeta", path: "/zeta")),
                ("10-alpha.json", jsonRule(id: "alpha", path: "/alpha")),
            ]
        )

        let first = PackLoader().load(
            baseRules: [],
            from: directory.url,
            currentOwlyVersion: "1.0.0"
        )
        let second = PackLoader().load(
            baseRules: [],
            from: directory.url,
            currentOwlyVersion: "1.0.0"
        )

        XCTAssertEqual(first.report.packs.map(\.directoryName), ["10-tools", "20-empty"])
        XCTAssertEqual(first.report.packs[0].loadedFiles, ["10-alpha.json", "20-zeta.yaml"])
        XCTAssertEqual(first.rules.map(\.id), ["alpha", "zeta"])
        XCTAssertEqual(first.report, second.report)
        XCTAssertEqual(first.rules, second.rules)
    }

    func testCustomOverrideAndDisableApplyAfterPackRules() throws {
        let packs = try PackTestDirectory()
        let custom = try PackTestDirectory()
        try packs.createPack(
            directory: "tools",
            id: "owly-rules-tools",
            rules: [
                ("cache.yaml", packRule(id: "pack_cache", path: "/pack/cache")),
                ("logs.yaml", packRule(id: "pack_logs", path: "/pack/logs")),
            ]
        )
        let packResult = PackLoader().load(
            baseRules: [],
            from: packs.url,
            currentOwlyVersion: "1.0.0"
        )
        try custom.write(
            "extends: pack_cache\nconfidence: 95\nreason: Local policy.",
            to: custom.url.appendingPathComponent("10-override.yaml")
        )
        try custom.write(
            "disable: pack_logs",
            to: custom.url.appendingPathComponent("20-disable.yaml")
        )

        let runtime = try CustomRuleLoader().load(
            baseRules: packResult.rules,
            builtInRuleCount: 0,
            packReport: packResult.report,
            from: custom.url
        )
        let override = try XCTUnwrap(runtime.registry.rule(forIdentifier: "pack_cache"))

        XCTAssertEqual(override.source, .customOverride)
        XCTAssertEqual(override.confidence, 0.95)
        XCTAssertNil(runtime.registry.rule(forIdentifier: "pack_logs"))
        XCTAssertEqual(runtime.report.overrideCount, 1)
        XCTAssertEqual(runtime.report.disabledCount, 1)
    }

    func testPackOperationsAreRejectedAndDoNotPartiallyLoad() throws {
        let directory = try PackTestDirectory()
        try directory.createPack(
            directory: "invalid",
            id: "owly-rules-invalid",
            rules: [
                ("10-valid.yaml", packRule(id: "valid", path: "/valid")),
                ("20-disable.yaml", "disable: built-in"),
            ]
        )

        let result = PackLoader().load(
            baseRules: [makeBuiltInRule()],
            from: directory.url,
            currentOwlyVersion: "1.0.0"
        )

        XCTAssertEqual(result.rules.map(\.id), ["built-in"])
        XCTAssertEqual(result.report.packs.first?.status, .invalid)
        XCTAssertTrue(
            result.report.packs[0].diagnostics.contains { $0.code == .invalidPackOperation }
        )
    }

    func testMalformedRuleDocumentsAndMissingRulesDirectoryRejectOnlyAffectedPacks() throws {
        let directory = try PackTestDirectory()
        let missingRules = try directory.createPack(
            directory: "10-missing-rules",
            id: "owly-rules-missing"
        )
        try FileManager.default.removeItem(
            at: missingRules.appendingPathComponent("rules")
        )
        try directory.createPack(
            directory: "20-malformed",
            id: "owly-rules-malformed",
            rules: [
                ("10-valid.yaml", packRule(id: "valid", path: "/valid")),
                ("20-invalid.json", "{not-json"),
            ]
        )
        try directory.createPack(
            directory: "30-valid",
            id: "owly-rules-valid",
            rules: [("rule.yml", packRule(id: "survivor", path: "/survivor"))]
        )

        let result = PackLoader().load(
            baseRules: [],
            from: directory.url,
            currentOwlyVersion: "1.0.0"
        )

        XCTAssertEqual(result.report.packs.map(\.status), [.invalid, .invalid, .compatible])
        XCTAssertEqual(result.rules.map(\.id), ["survivor"])
        XCTAssertEqual(
            result.report.packs[0].diagnostics.first?.code,
            .missingPackRulesDirectory
        )
        XCTAssertTrue(
            result.report.packs[1].diagnostics.contains { $0.code == .malformedDocument }
        )
    }

    private func makeBuiltInRule() -> Rule {
        Rule(
            id: "built-in",
            name: "Built In",
            pathPatterns: ["/built-in"],
            owner: "Owly",
            purpose: "Test base storage.",
            explanation: "Test base storage.",
            riskLevel: .review
        )
    }

    private func jsonRule(id: String, path: String) -> String {
        """
        {
          "id": "\(id)",
          "match": {"path": "\(path)"},
          "recommendation": "safe"
        }
        """
    }
}
// swiftlint:enable type_body_length
