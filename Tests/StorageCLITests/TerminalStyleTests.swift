import XCTest

@testable import StorageCLI

final class TerminalStyleTests: XCTestCase {
    private let success = OutputDocument(
        status: .success,
        message: "Owly Scan\n✓ Analysis complete\n\nRisk\n  Highest risk  Safe",
        fields: ["command": "scan"]
    )
    private let failure = OutputDocument(
        status: .failure,
        message: "Error: Permission denied\n\nExit code: 77",
        fields: ["exitCode": "77"]
    )

    func testAlwaysColorUsesSemanticANSIStyles() throws {
        let output = try TerminalPrinter(
            colorMode: .always,
            standardOutputIsTerminal: false,
            standardErrorIsTerminal: false
        ).render(success)

        XCTAssertTrue(output.contains("\u{001B}[1;34mOwly Scan\u{001B}[0m"))
        XCTAssertTrue(output.contains("\u{001B}[32m✓ Analysis complete\u{001B}[0m"))
        XCTAssertTrue(output.contains("\u{001B}[1;34mRisk\u{001B}[0m"))
        XCTAssertTrue(output.contains("\u{001B}[32m"))
        XCTAssertTrue(output.contains("Highest risk  Safe"))
    }

    func testNoColorAlwaysProducesPlainText() throws {
        let output = try TerminalPrinter(
            colorMode: .never,
            standardOutputIsTerminal: true,
            standardErrorIsTerminal: true
        ).render(success)

        XCTAssertEqual(output, success.message)
        XCTAssertFalse(output.contains("\u{001B}["))
    }

    func testAutomaticColorDisablesStylingForRedirectedStdout() throws {
        let output = try TerminalPrinter(
            colorMode: .automatic,
            standardOutputIsTerminal: false,
            standardErrorIsTerminal: true
        ).render(success)

        XCTAssertEqual(output, success.message)
    }

    func testAutomaticColorUsesStderrCapabilityForFailures() throws {
        let redirectedError = try TerminalPrinter(
            colorMode: .automatic,
            standardOutputIsTerminal: true,
            standardErrorIsTerminal: false
        ).render(failure)
        let terminalError = try TerminalPrinter(
            colorMode: .automatic,
            standardOutputIsTerminal: false,
            standardErrorIsTerminal: true
        ).render(failure)

        XCTAssertEqual(redirectedError, failure.message)
        XCTAssertTrue(
            terminalError.contains(
                "\u{001B}[1;31mError: Permission denied\u{001B}[0m"
            )
        )
    }

    func testReportAndJSONContentNeverReceiveTerminalANSISequences() throws {
        let report = OutputDocument(
            status: .success,
            message: "{\"schemaVersion\":1}",
            fields: [
                "command": "report",
                "format": "json",
            ]
        )
        let terminalOutput = try TerminalPrinter(
            colorMode: .always
        ).render(report)
        let jsonOutput = try JSONPrinter().render(success)

        XCTAssertEqual(terminalOutput, report.message)
        XCTAssertFalse(jsonOutput.contains("\u{001B}["))
    }
}
