import StorageCore
import XCTest

@testable import StorageCLI

final class CLIErrorPresentationTests: XCTestCase {
    func testPermissionDeniedPresentationIsActionableAndDeterministic() {
        let error = CLIError.engine(
            .scanner(
                .permissionDenied(
                    path: "/Users/example/Pictures/Photo Booth Library"
                )
            )
        )

        XCTAssertEqual(
            error.presentation.render(),
            """
            Error: Permission denied

            Owly could not access the requested filesystem item.

            Affected resource:
              /Users/example/Pictures/Photo Booth Library

            Suggestions:
            • Grant your terminal Full Disk Access in macOS System Settings.
            • Scan another directory that your account can read.

            Exit code: 77
            """
        )
    }

    func testPermissionDiagnosticsAreVisibleOnlyWhenRequested() {
        let diagnostic = ScannerDiagnostic(
            path: "/protected",
            api: .contentsOfDirectory,
            reason: "Operation not permitted",
            cocoaErrorCode: 257,
            posixErrorCode: 1
        )
        let error = CLIError.engine(
            .scanner(
                .permissionDeniedWithDiagnostics(
                    path: diagnostic.path,
                    diagnostic: diagnostic
                )
            )
        )

        let normal = error.presentation.render()
        let verbose = error.presentation.render(showDiagnostics: true)

        XCTAssertFalse(normal.contains("Diagnostics:"))
        XCTAssertFalse(normal.contains("Cocoa error code"))
        XCTAssertTrue(verbose.contains("Diagnostics:"))
        XCTAssertTrue(verbose.contains("Cocoa error code: 257"))
        XCTAssertTrue(verbose.contains("POSIX error code: 1"))
        XCTAssertTrue(verbose.contains(diagnostic.api.rawValue))
        XCTAssertTrue(verbose.hasSuffix("Exit code: 77"))
    }

    func testMissingPathPresentationNamesResourceAndRecoverySteps() {
        let rendered = CLIError.engine(
            .scanner(.itemNotFound(path: "/missing/project"))
        ).presentation.render()

        XCTAssertTrue(rendered.contains("Error: Path not found"))
        XCTAssertTrue(rendered.contains("/missing/project"))
        XCTAssertTrue(rendered.contains("Check the spelling and capitalization"))
        XCTAssertTrue(rendered.hasSuffix("Exit code: 66"))
    }

    func testInvalidArgumentsRemoveDuplicateErrorPrefix() {
        let rendered = CLIError.invalidArguments(
            message: "Error: Unexpected argument '--wat'\nUsage: owly scan"
        ).presentation.render()

        XCTAssertEqual(
            rendered.components(separatedBy: "Error:").count - 1,
            1
        )
        XCTAssertTrue(rendered.contains("Unexpected argument '--wat'"))
        XCTAssertTrue(rendered.contains("owly <command> --help"))
        XCTAssertFalse(rendered.contains("ParserError"))
    }

    func testReportWriteFailureProvidesDestinationAndNextSteps() {
        let rendered = CLIError.report(
            .outputWriteFailed(path: "/readonly/report.md")
        ).presentation.render()

        XCTAssertTrue(rendered.contains("Error: Report could not be written"))
        XCTAssertTrue(rendered.contains("/readonly/report.md"))
        XCTAssertTrue(rendered.contains("Choose a writable output directory"))
        XCTAssertTrue(rendered.hasSuffix("Exit code: 70"))
    }

    func testMalformedConfigurationAndJSONRemainTyped() {
        let configuration = CLIError.invalidConfiguration(
            message: "OWLY_LOG_LEVEL must be a supported level."
        ).presentation.render()
        let malformedJSON = CLIError.engine(
            .ruleLoading(.malformedJSON(source: "custom-rule.json"))
        ).presentation.render()

        XCTAssertTrue(configuration.contains("Error: Invalid configuration"))
        XCTAssertTrue(configuration.contains("supported level"))
        XCTAssertEqual(
            CLIError.invalidConfiguration(message: "invalid").exitCode,
            .usage
        )
        XCTAssertTrue(malformedJSON.contains("Error: Invalid rule JSON"))
        XCTAssertTrue(malformedJSON.contains("custom-rule.json"))
        XCTAssertEqual(
            CLIError.engine(
                .ruleLoading(.malformedJSON(source: "custom-rule.json"))
            ).exitCode,
            .dataError
        )
    }

    func testInternalFailureNeverExposesImplementationDetails() {
        let rendered = CLIError.internalFailure.presentation.render()

        XCTAssertFalse(rendered.contains("StorageCLI."))
        XCTAssertFalse(rendered.contains("Swift."))
        XCTAssertFalse(rendered.contains("stack"))
        XCTAssertTrue(rendered.contains("Retry with '--verbose'"))
    }
}
