import Foundation
import XCTest

@testable import StorageCLI
@testable import StorageCore

final class CustomRulesCLITests: XCTestCase {
    func testRulesCommandReportsNoCustomRules() throws {
        let directory = try CustomRulesCLITestDirectory()
        let cli = makeCLI(customRulesDirectory: directory.url)

        let execution = try waitForCLIResult {
            await cli.run(arguments: ["rules", "--no-color"])
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.hasPrefix("Owly Rules"))
        XCTAssertTrue(execution.output.contains("Built-in rules"))
        XCTAssertTrue(execution.output.contains("182"))
        XCTAssertTrue(execution.output.contains("No custom rules installed."))
    }

    func testRulesCommandReportsCustomSourcesAndWarnings() throws {
        let directory = try CustomRulesCLITestDirectory()
        try directory.write(
            """
            id: custom-cache
            match:
              path: /custom/cache
            recommendation: safe
            """,
            to: "company.yaml"
        )
        try directory.write("not: [valid", to: "invalid.yml")
        let cli = makeCLI(customRulesDirectory: directory.url)

        let execution = try waitForCLIResult {
            await cli.run(arguments: ["rules", "--no-color"])
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("Custom rules"))
        XCTAssertTrue(execution.output.contains("1"))
        XCTAssertTrue(execution.output.contains("company.yaml"))
        XCTAssertTrue(execution.output.contains("Validation Warnings"))
        XCTAssertTrue(execution.output.contains("invalid.yml"))
    }

    func testRulesJSONCompatibilityRemainsUnchanged() throws {
        let directory = try CustomRulesCLITestDirectory()
        try directory.write(
            """
            id: custom-cache
            match:
              path: /custom/cache
            recommendation: safe
            """,
            to: "company.yaml"
        )
        let cli = makeCLI(customRulesDirectory: directory.url)

        let execution = try waitForCLIResult {
            await cli.run(arguments: ["rules", "--json"])
        }
        let document = try JSONDecoder().decode(
            OutputDocument.self,
            from: Data(execution.output.utf8)
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(document.fields, ["command": "rules", "status": "registered"])
        XCTAssertTrue(document.message.contains("Command available"))
        XCTAssertFalse(execution.output.contains("custom-cache"))
    }
}

private extension CustomRulesCLITests {
    func makeCLI(customRulesDirectory: URL) -> OwlyCLI {
        let engine = StorageEngine(
            configuration: StorageEngineConfiguration(),
            scanner: UnusedCustomRulesScanner(),
            customRulesDirectory: customRulesDirectory
        )
        return OwlyCLI(
            context: CLIContext(
                configuration: CLIConfiguration(colorMode: .never),
                engine: engine
            )
        )
    }
}

private actor UnusedCustomRulesScanner: FileSystemScannerProtocol {
    func scan(
        at rootURL: URL,
        configuration: ScannerConfiguration,
        cancellation: ScannerCancellation,
        progress: ScannerProgressHandler?
    ) async throws -> ScanResult {
        throw ScannerError.itemNotFound(path: rootURL.path)
    }
}

private final class CustomRulesCLITestDirectory {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("OwlyCustomRulesCLI-\(UUID().uuidString)")
        try FileManager.default.createDirectory(
            at: url,
            withIntermediateDirectories: true
        )
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    func write(_ value: String, to filename: String) throws {
        try Data(value.utf8).write(to: url.appendingPathComponent(filename))
    }
}
