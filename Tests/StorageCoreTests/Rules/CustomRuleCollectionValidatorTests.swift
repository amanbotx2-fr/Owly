import Foundation
import XCTest

@testable import StorageCore

final class CustomRuleCollectionValidatorTests: XCTestCase {
    func testEmptyDirectoryIsValidAndNestedDirectoriesAreIgnored() throws {
        let directory = try ValidationTestDirectory()
        try directory.createDirectory(named: "nested")
        try directory.write(validRule(id: "nested", path: "/nested"), to: "nested/rule.yaml")

        let report = try CustomRuleCollectionValidator().validate(at: directory.url)

        XCTAssertTrue(report.isValid)
        XCTAssertEqual(report.fileCount, 0)
        XCTAssertEqual(report.ruleCount, 0)
        XCTAssertTrue(report.diagnostics.isEmpty)
    }

    func testValidatesSingleYAMLAndJSONFiles() throws {
        let directory = try ValidationTestDirectory()
        try directory.write(validRule(id: "yaml-rule", path: "/yaml"), to: "rule.yaml")
        try directory.write(
            """
            {
              "id": "json-rule",
              "match": {"path": "/json"},
              "recommendation": "review"
            }
            """,
            to: "rule.json"
        )

        let yaml = try CustomRuleCollectionValidator().validate(
            at: directory.url.appendingPathComponent("rule.yaml")
        )
        let json = try CustomRuleCollectionValidator().validate(
            at: directory.url.appendingPathComponent("rule.json")
        )

        XCTAssertTrue(yaml.isValid)
        XCTAssertEqual(yaml.files.first?.operation, .add)
        XCTAssertEqual(yaml.files.first?.ruleIdentifier, "yaml-rule")
        XCTAssertTrue(json.isValid)
        XCTAssertEqual(json.ruleCount, 1)
    }

    func testMalformedYAMLJSONAndUnsupportedFieldsAreReportedIndependently() throws {
        let directory = try ValidationTestDirectory()
        try directory.write("not: [valid", to: "10-malformed.yaml")
        try directory.write("{broken", to: "20-malformed.json")
        try directory.write(
            validRule(id: "unknown-field", path: "/unknown") + "\nunsupportedValue: true",
            to: "30-unknown.yml"
        )
        try directory.write(validRule(id: "valid", path: "/valid"), to: "40-valid.yaml")

        let report = try CustomRuleCollectionValidator().validate(at: directory.url)

        XCTAssertFalse(report.isValid)
        XCTAssertEqual(report.fileCount, 4)
        XCTAssertEqual(report.ruleCount, 2)
        XCTAssertEqual(
            report.diagnostics.map(\.code),
            [.malformedDocument, .malformedDocument, .unsupportedField]
        )
        XCTAssertEqual(report.files.last?.ruleIdentifier, "valid")
        XCTAssertTrue(report.files.last?.isValid == true)
    }

    func testCrossFileDuplicateOverrideInheritanceAndDisableChecksUseStartupSemantics() throws {
        let directory = try ValidationTestDirectory()
        try directory.write(validRule(id: "duplicate", path: "/one"), to: "10-one.yaml")
        try directory.write(validRule(id: "duplicate", path: "/two"), to: "20-two.yaml")
        try directory.write("extends: chrome-cache\nconfidence: 95", to: "30-override.yaml")
        try directory.write("extends: chrome-cache\nconfidence: 94", to: "40-override.yaml")
        try directory.write("id: alpha\nextends: beta", to: "50-alpha.yaml")
        try directory.write("id: beta\nextends: alpha", to: "60-beta.yaml")
        try directory.write("id: orphan\nextends: missing", to: "70-orphan.yaml")
        try directory.write("disable: does-not-exist", to: "80-disable.yaml")

        let report = try CustomRuleCollectionValidator().validate(at: directory.url)
        let codes = report.diagnostics.map(\.code)

        XCTAssertTrue(codes.contains(.duplicateIdentifier))
        XCTAssertTrue(codes.contains(.duplicateOverride))
        XCTAssertTrue(codes.contains(.circularInheritance))
        XCTAssertGreaterThanOrEqual(codes.count(where: { $0 == .missingParent }), 2)
        XCTAssertEqual(report.errorCount, report.diagnostics.count)
        XCTAssertEqual(report.warningCount, 0)
    }

    func testVerboseMetadataDescribesOverrideAndInheritance() throws {
        let directory = try ValidationTestDirectory()
        try directory.write(
            "extends: chrome-cache\nconfidence: 95\nreason: Team policy.",
            to: "10-override.yaml"
        )
        try directory.write(validRule(id: "base", path: "/base"), to: "20-base.yaml")
        try directory.write(
            "id: child\nextends: base\nmatch:\n  path: /child",
            to: "30-child.yaml"
        )

        let report = try CustomRuleCollectionValidator().validate(at: directory.url)
        let override = try XCTUnwrap(report.files.first)
        let child = try XCTUnwrap(report.files.last)

        XCTAssertEqual(override.operation, .override)
        XCTAssertEqual(override.parentIdentifier, "chrome-cache")
        XCTAssertEqual(override.overriddenFields, ["confidence", "reason"])
        XCTAssertEqual(child.operation, .inherit)
        XCTAssertEqual(child.inheritanceChain, ["child", "base"])
    }

    func testDiagnosticsAreSortedByFileRuleLineAndSeverity() {
        let diagnostics = [
            CustomRuleDiagnostic(
                code: .invalidConfidence,
                severity: .warning,
                file: "/rules/b.yaml",
                ruleIdentifier: "zeta",
                reason: "warning",
                line: 8
            ),
            CustomRuleDiagnostic(
                code: .malformedPattern,
                file: "/rules/a.yaml",
                ruleIdentifier: "beta",
                reason: "later rule",
                line: 2
            ),
            CustomRuleDiagnostic(
                code: .invalidPriority,
                file: "/rules/a.yaml",
                ruleIdentifier: "alpha",
                reason: "later line",
                line: 9
            ),
            CustomRuleDiagnostic(
                code: .invalidConfidence,
                file: "/rules/a.yaml",
                ruleIdentifier: "alpha",
                reason: "earlier line",
                line: 3
            ),
        ]

        let report = CustomRuleCollectionValidationReport(
            target: "/rules",
            files: [],
            diagnostics: diagnostics
        )

        XCTAssertEqual(
            report.diagnostics.map(\.reason),
            ["earlier line", "later line", "later rule", "warning"]
        )

        let warningOnly = CustomRuleCollectionValidationReport(
            target: "/rules",
            files: [],
            diagnostics: [diagnostics[0]]
        )
        XCTAssertTrue(warningOnly.isValid)
        XCTAssertEqual(warningOnly.warningCount, 1)
    }

    func testMissingAndUnreadableTargetsUseTypedFilesystemFailures() throws {
        let directory = try ValidationTestDirectory()
        let missing = directory.url.appendingPathComponent("missing.yaml")

        XCTAssertThrowsError(try CustomRuleCollectionValidator().validate(at: missing)) { error in
            XCTAssertEqual(
                error as? CustomRuleValidationInputError,
                .notFound(path: missing.path)
            )
        }

        let unreadable = directory.url.appendingPathComponent("unreadable.yaml")
        try Data(validRule(id: "unreadable", path: "/unreadable").utf8).write(to: unreadable)
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: unreadable.path)
        defer {
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o600],
                ofItemAtPath: unreadable.path
            )
        }

        XCTAssertThrowsError(
            try CustomRuleCollectionValidator().validate(at: unreadable)
        ) { error in
            XCTAssertEqual(
                error as? CustomRuleValidationInputError,
                .unreadable(path: unreadable.path)
            )
        }
    }

    func testMissingDefaultDirectoryCanBeTreatedAsEmpty() throws {
        let directory = try ValidationTestDirectory()
        let missing = directory.url.appendingPathComponent("missing", isDirectory: true)

        let report = try CustomRuleCollectionValidator().validate(
            at: missing,
            missingDirectoryIsEmpty: true
        )

        XCTAssertTrue(report.isValid)
        XCTAssertEqual(report.fileCount, 0)
    }

    func testUnreadableDirectoryUsesTypedFilesystemFailure() throws {
        let directory = try ValidationTestDirectory()
        let unreadable = directory.url.appendingPathComponent("protected", isDirectory: true)
        try FileManager.default.createDirectory(at: unreadable, withIntermediateDirectories: true)
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: unreadable.path)
        defer {
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o700],
                ofItemAtPath: unreadable.path
            )
        }

        XCTAssertThrowsError(
            try CustomRuleCollectionValidator().validate(at: unreadable)
        ) { error in
            XCTAssertEqual(
                error as? CustomRuleValidationInputError,
                .unreadable(path: unreadable.path)
            )
        }
    }
}

private extension CustomRuleCollectionValidatorTests {
    func validRule(id: String, path: String) -> String {
        """
        id: \(id)
        match:
          path: \(path)
        recommendation: safe
        """
    }
}

private final class ValidationTestDirectory {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("OwlyRuleValidation-\(UUID().uuidString)")
        try FileManager.default.createDirectory(
            at: url,
            withIntermediateDirectories: true
        )
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    func createDirectory(named name: String) throws {
        try FileManager.default.createDirectory(
            at: url.appendingPathComponent(name),
            withIntermediateDirectories: true
        )
    }

    func write(_ value: String, to path: String) throws {
        try Data(value.utf8).write(to: url.appendingPathComponent(path))
    }
}
