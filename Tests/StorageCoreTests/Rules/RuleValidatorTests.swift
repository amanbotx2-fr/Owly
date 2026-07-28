import XCTest

@testable import StorageCore

final class RuleValidatorTests: XCTestCase {
    private let validator = RuleValidator()

    func testValidRuleAndRuleSetPassValidation() throws {
        let xcode = RuleFixtures.ruleFile()
        let docker = RuleFixtures.ruleFile(
            id: "docker-cache",
            application: "Docker",
            owner: "Docker",
            category: .cache,
            pathPatterns: ["~/Library/Containers/com.docker.docker/"]
        )

        XCTAssertNoThrow(try validator.validate(xcode))
        XCTAssertNoThrow(try validator.validate([xcode, docker]))
    }

    func testRejectsUnsupportedSchemaVersion() {
        let ruleFile = RuleFixtures.ruleFile(
            schemaVersion: RuleVersion(rawValue: 2)
        )

        XCTAssertThrowsError(try validator.validate(ruleFile)) { error in
            XCTAssertEqual(
                error as? RuleError,
                .unsupportedSchemaVersion(
                    version: 2,
                    ruleID: "xcode-derived-data"
                )
            )
        }
    }

    func testRejectsDuplicateRuleIDs() {
        let first = RuleFixtures.ruleFile()
        let duplicate = RuleFixtures.ruleFile(
            pathPatterns: ["~/Library/Caches/com.apple.dt.Xcode/"]
        )

        XCTAssertThrowsError(try validator.validate([first, duplicate])) { error in
            XCTAssertEqual(error as? RuleError, .duplicateRuleID("xcode-derived-data"))
        }
    }

    func testRejectsDuplicatePathPatternsInsideOneRule() {
        let pattern = "~/Library/Developer/Xcode/DerivedData/"
        let ruleFile = RuleFixtures.ruleFile(pathPatterns: [pattern, pattern])

        XCTAssertThrowsError(try validator.validate(ruleFile)) { error in
            XCTAssertEqual(
                error as? RuleError,
                .duplicatePathPattern(
                    pattern: pattern,
                    ruleID: "xcode-derived-data"
                )
            )
        }
    }

    func testRejectsDuplicatePathPatternsAcrossRuleFiles() {
        let pattern = "~/Library/Developer/Xcode/DerivedData/"
        let first = RuleFixtures.ruleFile(pathPatterns: [pattern])
        let second = RuleFixtures.ruleFile(
            id: "another-rule",
            application: "Another App",
            pathPatterns: [pattern]
        )

        XCTAssertThrowsError(try validator.validate([first, second])) { error in
            XCTAssertEqual(
                error as? RuleError,
                .duplicatePathPattern(pattern: pattern, ruleID: "another-rule")
            )
        }
    }

    func testRejectsEmptyRequiredTextFields() {
        let ruleFile = RuleFixtures.ruleFile(application: " \n ")

        XCTAssertThrowsError(try validator.validate(ruleFile)) { error in
            XCTAssertEqual(
                error as? RuleError,
                .emptyRequiredField(
                    field: "application",
                    ruleID: "xcode-derived-data"
                )
            )
        }
    }

    func testRejectsMissingAndEmptyPathPatterns() {
        let missingPatterns = RuleFixtures.ruleFile(pathPatterns: [])
        let emptyPattern = RuleFixtures.ruleFile(pathPatterns: [""])

        XCTAssertThrowsError(try validator.validate(missingPatterns)) { error in
            XCTAssertEqual(
                error as? RuleError,
                .missingPathPatterns(ruleID: "xcode-derived-data")
            )
        }
        XCTAssertThrowsError(try validator.validate(emptyPattern)) { error in
            XCTAssertEqual(
                error as? RuleError,
                .emptyRequiredField(
                    field: "pathPatterns[0]",
                    ruleID: "xcode-derived-data"
                )
            )
        }
    }

    func testRejectsOutOfRangeConfidence() {
        let ruleFile = RuleFixtures.ruleFile(confidence: 1.01)

        XCTAssertThrowsError(try validator.validate(ruleFile)) { error in
            XCTAssertEqual(
                error as? RuleError,
                .invalidConfidence(
                    ruleID: "xcode-derived-data",
                    value: 1.01
                )
            )
        }
    }

    func testRejectsEmptyOptionalReferencesWhenPresent() {
        let ruleFile = RuleFixtures.ruleFile(references: [" "])

        XCTAssertThrowsError(try validator.validate(ruleFile)) { error in
            XCTAssertEqual(
                error as? RuleError,
                .emptyRequiredField(
                    field: "references[0]",
                    ruleID: "xcode-derived-data"
                )
            )
        }
    }
}
