import XCTest

@testable import StorageCLI

final class HTMLReportCommandTests: XCTestCase {
    func testHTMLWritesOneStandaloneDocumentAfterOneAnalysis() throws {
        let scanner = scanner()
        let writer = ReportFileWriterStub()
        let execution = try execute(
            makeReportCLI(scanner: scanner, reportFileWriter: writer),
            arguments: ["report", "--html", "storage-report.html"]
        )
        let writes = try waitForCLIResult { await writer.writes() }
        let scannedURLs = try waitForCLIResult { await scanner.receivedURLs() }
        let write = try XCTUnwrap(writes.first)

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(scannedURLs.map(\.path), [CleanCommandFixtures.rootPath])
        XCTAssertEqual(write.url.path, "/workspace/storage-report.html")
        XCTAssertTrue(write.report.hasPrefix("<!doctype html>"))
        XCTAssertTrue(write.report.hasSuffix("</html>"))
        XCTAssertTrue(execution.output.contains("✓ Report written"))
        XCTAssertTrue(execution.output.contains("HTML"))
        XCTAssertTrue(execution.output.contains("Auto"))
    }

    func testThemeSelectionChangesOnlyTheEmbeddedThemeAttribute() throws {
        let lightWriter = ReportFileWriterStub()
        let darkWriter = ReportFileWriterStub()

        _ = try execute(
            makeReportCLI(scanner: scanner(), reportFileWriter: lightWriter),
            arguments: ["report", "--html", "light.html", "--theme", "light"]
        )
        _ = try execute(
            makeReportCLI(scanner: scanner(), reportFileWriter: darkWriter),
            arguments: ["report", "--html", "dark.html", "--theme", "dark"]
        )
        let light = try XCTUnwrap(try waitForCLIResult { await lightWriter.writes() }.first)
        let dark = try XCTUnwrap(try waitForCLIResult { await darkWriter.writes() }.first)

        XCTAssertTrue(light.report.contains(#"data-theme="light""#))
        XCTAssertTrue(dark.report.contains(#"data-theme="dark""#))
        XCTAssertEqual(
            light.report.replacingOccurrences(
                of: #"<html lang="en" data-theme="light">"#,
                with: #"<html lang="en" data-theme>"#
            ),
            dark.report.replacingOccurrences(
                of: #"<html lang="en" data-theme="dark">"#,
                with: #"<html lang="en" data-theme>"#
            )
        )
    }

    func testOpenUsesInjectedNativeBoundaryAfterWriting() throws {
        let writer = ReportFileWriterStub()
        let opener = ReportOpenerStub()
        let execution = try execute(
            makeReportCLI(
                scanner: scanner(),
                reportFileWriter: writer,
                reportOpener: opener
            ),
            arguments: ["report", "--html", "report.html", "--open"]
        )
        let openedURLs = try waitForCLIResult { await opener.urls() }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(openedURLs.map(\.path), ["/workspace/report.html"])
        XCTAssertTrue(execution.output.contains("Opened"))
        XCTAssertTrue(execution.output.contains("Yes"))
    }

    func testOpenFailureUsesExistingSoftwareExitCodeAndActionableError() throws {
        let writer = ReportFileWriterStub()
        let opener = ReportOpenerStub(result: false)
        let execution = try execute(
            makeReportCLI(
                scanner: scanner(),
                reportFileWriter: writer,
                reportOpener: opener
            ),
            arguments: ["report", "--html", "report.html", "--open"]
        )
        let writes = try waitForCLIResult { await writer.writes() }

        XCTAssertEqual(execution.exitCode, .software)
        XCTAssertEqual(writes.count, 1)
        XCTAssertTrue(execution.output.contains("Error: Report could not be opened"))
        XCTAssertTrue(execution.output.contains("/workspace/report.html"))
        XCTAssertTrue(execution.output.contains("Open the saved report"))
        XCTAssertFalse(execution.output.contains("NSWorkspace"))
    }

    func testInvalidHTMLCombinationsFailBeforeAnalysis() throws {
        let scanner = scanner()
        let cli = makeReportCLI(scanner: scanner)
        let arguments = [
            ["report", "--html", "report.html", "--json"],
            ["report", "--html", "report.html", "--output", "other.html"],
            ["report", "--open"],
            ["report", "--theme", "dark"],
            ["report", "--html", "report.html", "--theme", "sepia"],
            ["report", "--html", "report.html", "--pretty"],
        ]

        for command in arguments {
            let execution = try execute(cli, arguments: command)
            XCTAssertEqual(execution.exitCode, .usage, "Expected usage failure for \(command)")
        }
        XCTAssertEqual(try waitForCLIResult { await scanner.receivedURLs() }, [])
    }

    private func scanner() -> SequentialCleanScannerStub {
        SequentialCleanScannerStub(
            outcomes: [.success(CleanCommandFixtures.scanResult())]
        )
    }

    private func execute(
        _ cli: OwlyCLI,
        arguments: [String]
    ) throws -> CLIExecution {
        try waitForCLIResult {
            await cli.run(arguments: arguments)
        }
    }
}
