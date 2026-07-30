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
            schemaVersion: RuleVersion(rawValue: 3)
        )

        XCTAssertThrowsError(try validator.validate(ruleFile)) { error in
            XCTAssertEqual(
                error as? RuleError,
                .unsupportedSchemaVersion(
                    version: 3,
                    ruleID: "xcode-derived-data"
                )
            )
        }
    }

    func testAcceptsCompleteVersionTwoMetadata() {
        XCTAssertNoThrow(
            try validator.validate(RuleFixtures.version2RuleFile())
        )
    }

    func testRejectsMissingVersionTwoMetadata() {
        let ruleFile = RuleFixtures.version2RuleFile(author: nil)

        XCTAssertThrowsError(try validator.validate(ruleFile)) { error in
            XCTAssertEqual(
                error as? RuleValidationIssue,
                .missingMetadata(
                    field: "author",
                    ruleID: "xcode-derived-data"
                )
            )
        }
    }

    func testRejectsInvalidPriorities() {
        for priority in [-1, 1_001] {
            let ruleFile = RuleFixtures.version2RuleFile(priority: priority)

            XCTAssertThrowsError(try validator.validate(ruleFile)) { error in
                XCTAssertEqual(
                    error as? RuleValidationIssue,
                    .invalidPriority(
                        ruleID: "xcode-derived-data",
                        value: priority
                    )
                )
            }
        }
    }

    func testRejectsMalformedPatternsDuringValidation() {
        let pattern = "/Library/**"
        let ruleFile = RuleFixtures.ruleFile(pathPatterns: [pattern])

        XCTAssertThrowsError(try validator.validate(ruleFile)) { error in
            XCTAssertEqual(
                error as? RuleValidationIssue,
                .malformedPathPattern(
                    ruleID: "xcode-derived-data",
                    patternIndex: 0,
                    pattern: pattern,
                    reason: .unsupportedSyntax(
                        token: "**",
                        pattern: pattern
                    )
                )
            )
        }
    }

    func testRejectsInvalidAndReversedMacOSVersionRanges() {
        let malformed = RuleFixtures.version2RuleFile(
            supportedMacOSVersions: SupportedMacOSVersions(minimum: "macOS 13")
        )
        let reversed = RuleFixtures.version2RuleFile(
            supportedMacOSVersions: SupportedMacOSVersions(
                minimum: "15.0",
                maximum: "14.5"
            )
        )

        XCTAssertThrowsError(try validator.validate(malformed)) { error in
            XCTAssertEqual(
                error as? RuleValidationIssue,
                .invalidMacOSVersion(
                    field: "supportedMacOSVersions.minimum",
                    value: "macOS 13",
                    ruleID: "xcode-derived-data"
                )
            )
        }
        XCTAssertThrowsError(try validator.validate(reversed)) { error in
            XCTAssertEqual(
                error as? RuleValidationIssue,
                .invalidMacOSVersionRange(
                    minimum: "15.0",
                    maximum: "14.5",
                    ruleID: "xcode-derived-data"
                )
            )
        }
    }

    func testValidationReportAccumulatesIndependentFailures() {
        let invalidPriority = RuleFixtures.version2RuleFile(priority: -1)
        let invalidPattern = RuleFixtures.ruleFile(
            id: "invalid-pattern",
            pathPatterns: ["/invalid/**"]
        )

        let report = validator.validationReport(
            for: [invalidPriority, invalidPattern]
        )

        XCTAssertFalse(report.isValid)
        XCTAssertEqual(report.validRuleCount, 0)
        XCTAssertEqual(
            report.diagnostics.map(\.code),
            [.invalidPriority, .malformedPathPattern]
        )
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
