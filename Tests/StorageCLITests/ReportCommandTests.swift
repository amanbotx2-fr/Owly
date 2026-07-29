import Foundation
import XCTest

@testable import StorageCLI

final class ReportCommandTests: XCTestCase {
    func testDefaultMarkdownWritesCompleteReportToStdout() throws {
        let scanner = scanner()
        let execution = try execute(
            makeReportCLI(scanner: scanner),
            arguments: ["report"]
        )
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.hasPrefix("# Owly Storage Report"))
        XCTAssertTrue(execution.output.contains("## Cleanup Summary"))
        XCTAssertEqual(receivedURLs.map(\.path), [CleanCommandFixtures.rootPath])
    }

    func testJSONAndPrettyJSONWriteStandaloneVersionedDocuments() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .success(CleanCommandFixtures.scanResult()),
                .success(CleanCommandFixtures.scanResult()),
            ]
        )
        let cli = makeReportCLI(scanner: scanner)

        let compact = try execute(
            cli,
            arguments: ["report", "--json"]
        )
        let pretty = try execute(
            cli,
            arguments: ["report", "--json", "--pretty"]
        )
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        XCTAssertEqual(compact.exitCode, .success)
        XCTAssertFalse(compact.output.contains("\n"))
        XCTAssertTrue(pretty.output.contains("\n"))
        XCTAssertEqual(
            try decoder.decode(
                ReportDocument.self,
                from: Data(compact.output.utf8)
            ),
            try decoder.decode(
                ReportDocument.self,
                from: Data(pretty.output.utf8)
            )
        )
    }

    func testCSVWritesOneRowPerAnalyzedNodeToStdout() throws {
        let execution = try execute(
            makeReportCLI(scanner: scanner()),
            arguments: ["report", "--csv"]
        )
        let records = execution.output.components(separatedBy: "\r\n")

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.hasPrefix("path,application,category"))
        XCTAssertEqual(records.count, 10)
    }

    func testVerboseMarkdownAddsAnalyzedNodeTable() throws {
        let execution = try execute(
            makeReportCLI(scanner: scanner()),
            arguments: ["report", "--markdown", "--verbose", "--no-color"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("## Analyzed Nodes"))
        XCTAssertTrue(execution.output.contains("/workspace/alpha-cache"))
    }

    func testOutputFileReceivesRenderedContentAndStdoutConfirmsPath() throws {
        let scanner = scanner()
        let writer = ReportFileWriterStub()
        let execution = try execute(
            makeReportCLI(
                scanner: scanner,
                reportFileWriter: writer
            ),
            arguments: [
                "report",
                "--json",
                "--output",
                "reports/storage.json",
                "--verbose",
            ]
        )
        let writes = try waitForCLIResult {
            await writer.writes()
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(writes.count, 1)
        XCTAssertEqual(
            writes[0].url.path,
            "/workspace/reports/storage.json"
        )
        XCTAssertTrue(writes[0].report.hasPrefix(#"{"analyses":"#))
        XCTAssertTrue(execution.output.contains("✓ Report written"))
        XCTAssertTrue(execution.output.contains(writes[0].url.path))
        XCTAssertTrue(execution.output.contains("Format"))
        XCTAssertTrue(execution.output.contains("JSON"))
        XCTAssertFalse(execution.output.contains(#""schemaVersion""#))
    }

    func testNativeFileWriterWritesUTF8Report() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(
            "owly-report-\(UUID().uuidString)",
            isDirectory: true
        )
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: false
        )
        defer {
            try? FileManager.default.removeItem(at: directory)
        }
        let outputURL = directory.appendingPathComponent("report.md")

        try waitForCLIResult {
            try await NativeReportFileWriter().write(
                "# Owly\nStorage ✓",
                to: outputURL
            )
        }

        XCTAssertEqual(
            try String(contentsOf: outputURL, encoding: .utf8),
            "# Owly\nStorage ✓"
        )
    }

    func testEmptyAnalysisProducesSuccessfulEmptyReports() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .success(CleanCommandFixtures.emptyScanResult()),
                .success(CleanCommandFixtures.emptyScanResult()),
            ]
        )
        let cli = makeReportCLI(scanner: scanner)

        let markdown = try execute(
            cli,
            arguments: ["report"]
        )
        let csv = try execute(
            cli,
            arguments: ["report", "--csv"]
        )

        XCTAssertEqual(markdown.exitCode, .success)
        XCTAssertTrue(markdown.output.contains("| Analyzed nodes | 0 |"))
        XCTAssertEqual(
            csv.output,
            "path,application,category,ownership,recommendation,risk,confidence,"
                + "recoverableBytes,deletionSafety\r\n"
        )
    }

    func testInvalidFormatCombinationsReturnUsageWithoutAnalysis() throws {
        let scanner = scanner()
        let cli = makeReportCLI(scanner: scanner)

        let conflicting = try execute(
            cli,
            arguments: ["report", "--markdown", "--json"]
        )
        let invalidPretty = try execute(
            cli,
            arguments: ["report", "--pretty"]
        )
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(conflicting.exitCode, .usage)
        XCTAssertTrue(conflicting.output.contains("Select only one"))
        XCTAssertEqual(invalidPretty.exitCode, .usage)
        XCTAssertTrue(invalidPretty.output.contains("--pretty"))
        XCTAssertEqual(receivedURLs, [])
    }

    func testFileWriteFailureUsesTypedCLIErrorWithoutInternals() throws {
        let writer = ReportFileWriterStub(
            failure: .outputWriteFailed(path: "/workspace/failure.csv")
        )
        let execution = try execute(
            makeReportCLI(
                scanner: scanner(),
                reportFileWriter: writer
            ),
            arguments: [
                "report",
                "--csv",
                "--output",
                "failure.csv",
            ]
        )

        XCTAssertEqual(execution.exitCode, .software)
        XCTAssertTrue(
            execution.output.contains("Error: Report could not be written")
        )
        XCTAssertTrue(execution.output.contains("/workspace/failure.csv"))
        XCTAssertTrue(execution.output.contains("Suggestions:"))
        XCTAssertFalse(execution.output.contains("ReportError"))
        XCTAssertFalse(execution.output.contains("Foundation"))
    }

    func testPermissionFailureUsesExistingEngineErrorMapping() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .failure(.permissionDenied(path: CleanCommandFixtures.rootPath))
            ]
        )
        let execution = try execute(
            makeReportCLI(scanner: scanner),
            arguments: ["report", "--json"]
        )

        XCTAssertEqual(execution.exitCode, .noPermission)
        XCTAssertTrue(execution.output.contains("Permission denied"))
        XCTAssertFalse(execution.output.contains("ScannerError"))
    }

    func testRepeatedReportExecutionIsDeterministic() throws {
        let scanner = SequentialCleanScannerStub(
            outcomes: [
                .success(CleanCommandFixtures.scanResult()),
                .success(CleanCommandFixtures.scanResult()),
            ]
        )
        let cli = makeReportCLI(scanner: scanner)

        let first = try execute(
            cli,
            arguments: ["report", "--json"]
        )
        let second = try execute(
            cli,
            arguments: ["report", "--json"]
        )

        XCTAssertEqual(first, second)
    }

    private func scanner() -> SequentialCleanScannerStub {
        SequentialCleanScannerStub(
            outcomes: [
                .success(CleanCommandFixtures.scanResult())
            ]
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
