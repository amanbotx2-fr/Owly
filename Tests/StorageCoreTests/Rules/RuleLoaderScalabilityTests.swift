import Foundation
import XCTest

@testable import StorageCore

final class RuleLoaderScalabilityTests: XCTestCase {
    private let loader = RuleLoader()

    func testDirectoryLoadingRecursivelyUsesStableFullPathOrder() throws {
        let directory = try RuleTestDirectory()
        _ = try directory.write(
            RuleFixtures.jsonData(
                id: "nested-rule",
                overrides: ["pathPatterns": ["/nested"]]
            ),
            to: "b/nested.json"
        )
        _ = try directory.write(
            RuleFixtures.jsonData(
                id: "root-rule",
                overrides: ["pathPatterns": ["/root"]]
            ),
            to: "a.json"
        )
        _ = try directory.write(
            RuleFixtures.jsonData(
                id: "deeper-rule",
                overrides: ["pathPatterns": ["/deeper"]]
            ),
            to: "a/deeper.json"
        )

        let first = try loader.loadRules(in: directory.url)
        let second = try loader.loadRules(in: directory.url)

        XCTAssertEqual(
            first.map(\.id),
            ["root-rule", "deeper-rule", "nested-rule"]
        )
        XCTAssertEqual(second, first)
    }

    func testLoadsCompiledRegistryWithoutReorderingRulesOrPatterns() throws {
        let directory = try RuleTestDirectory()
        let firstURL = try directory.write(
            RuleFixtures.jsonData(
                id: "first-rule",
                overrides: [
                    "pathPatterns": ["/first", "/first/"]
                ]
            ),
            to: "first.json"
        )
        let secondURL = try directory.write(
            RuleFixtures.jsonData(
                id: "second-rule",
                overrides: ["pathPatterns": ["/second"]]
            ),
            to: "second.json"
        )

        let registry = try loader.loadRegistry(at: [secondURL, firstURL])

        XCTAssertEqual(registry.rules.map(\.id), ["second-rule", "first-rule"])
        XCTAssertEqual(
            registry.compiledRules[1].patterns.map(\.pattern.original),
            ["/first", "/first/"]
        )
    }

    func testValidationReportCollectsMalformedAndDuplicateRuleDiagnostics() throws {
        let directory = try RuleTestDirectory()
        let malformedURL = try directory.write(
            Data(#"{"id":"broken""#.utf8),
            to: "a-malformed.json"
        )
        let firstURL = try directory.write(
            RuleFixtures.jsonData(),
            to: "b-first.json"
        )
        let duplicateURL = try directory.write(
            RuleFixtures.jsonData(
                overrides: ["pathPatterns": ["/different"]]
            ),
            to: "c-duplicate.json"
        )

        let report = loader.validationReport(
            at: [malformedURL, firstURL, duplicateURL]
        )

        XCTAssertFalse(report.isValid)
        XCTAssertEqual(report.discoveredFileCount, 3)
        XCTAssertEqual(report.decodedRuleCount, 2)
        XCTAssertEqual(report.validRuleCount, 1)
        XCTAssertEqual(
            report.diagnostics.map(\.code),
            [.malformedJSON, .duplicateRuleIdentifier]
        )
        XCTAssertEqual(
            report.diagnostics.map(\.source),
            [malformedURL.absoluteString, duplicateURL.path]
        )
    }
}
