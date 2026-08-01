import Foundation
import XCTest

@testable import StorageCLI
@testable import StorageCore

final class PacksCommandTests: XCTestCase {
    func testNoInstalledPacksProducesConciseTerminalOutput() throws {
        let directory = try CLIPackTestDirectory()
        let execution = try runCLI(
            packsDirectory: directory.url, arguments: ["packs", "--no-color"])

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.hasPrefix("Owly Rule Packs"))
        XCTAssertTrue(execution.output.contains("No Rule Packs installed."))
        XCTAssertTrue(execution.output.contains(directory.url.path))
    }

    func testCompatibleAndIncompatiblePacksProduceDeterministicTerminalOutput() throws {
        let directory = try CLIPackTestDirectory()
        try directory.createPack(
            directory: "10-ai",
            id: "owly-rules-ai",
            name: "AI & Machine Learning",
            minimumOwlyVersion: "1.0.0",
            ruleID: "ollama_models"
        )
        try directory.createPack(
            directory: "20-future",
            id: "owly-rules-future",
            name: "Future Rules",
            minimumOwlyVersion: "9.0.0",
            ruleID: "future_cache"
        )

        let first = try runCLI(
            packsDirectory: directory.url,
            arguments: ["packs", "--verbose", "--no-color"]
        )
        let second = try runCLI(
            packsDirectory: directory.url,
            arguments: ["packs", "--verbose", "--no-color"]
        )

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.exitCode, .success)
        XCTAssertTrue(first.output.contains("AI & Machine Learning"))
        XCTAssertTrue(first.output.contains("Compatible"))
        XCTAssertTrue(first.output.contains("Future Rules"))
        XCTAssertTrue(first.output.contains("Incompatible"))
        XCTAssertTrue(first.output.contains("Requires"))
        XCTAssertTrue(first.output.contains("Owly 9.0.0"))
    }

    func testJSONOutputUsesStableVersionOneSchema() throws {
        let directory = try CLIPackTestDirectory()
        try directory.createPack(
            directory: "ai",
            id: "owly-rules-ai",
            name: "AI & Machine Learning",
            minimumOwlyVersion: "1.0.0",
            ruleID: "ollama_models"
        )

        let execution = try runCLI(
            packsDirectory: directory.url,
            arguments: ["packs", "--json"]
        )
        let output = try JSONDecoder().decode(
            PackCommandOutput.self,
            from: Data(execution.output.utf8)
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(output.schemaVersion, 1)
        XCTAssertEqual(output.command, "packs")
        XCTAssertEqual(output.installedPacks, 1)
        XCTAssertEqual(output.compatiblePacks, 1)
        XCTAssertEqual(output.packRules, 1)
        XCTAssertEqual(output.packs.first?.id, "owly-rules-ai")
        XCTAssertEqual(output.packs.first?.status, .compatible)
        XCTAssertEqual(
            execution.output,
            try JSONPrinter().render(
                OutputDocument(
                    status: .success,
                    message: "ignored",
                    payload: .packs(output)
                )
            )
        )
    }

    func testStorageEngineCachesPackDiscoveryAtInitialization() throws {
        let directory = try CLIPackTestDirectory()
        let pack = try directory.createPack(
            directory: "ai",
            id: "owly-rules-ai",
            name: "AI & Machine Learning",
            minimumOwlyVersion: "1.0.0",
            ruleID: "ollama_models"
        )
        let engine = makeEngine(packsDirectory: directory.url)
        let first = try engine.ruleRuntimeReport()
        try FileManager.default.removeItem(at: pack)
        let second = try engine.ruleRuntimeReport()

        XCTAssertEqual(first, second)
        XCTAssertEqual(second.packReport?.packRuleCount, 1)
    }

    func testStorageEngineAnalyzesWithPackRuleWithoutRuntimeFilesystemLookup() throws {
        let directory = try CLIPackTestDirectory()
        try directory.createPack(
            directory: "application",
            id: "owly-rules-application",
            name: "Application Rules",
            minimumOwlyVersion: "1.0.0",
            ruleID: "pack_application",
            path: ExplainCommandFixtures.applicationPath
        )
        let result = ExplainCommandFixtures.applicationResult()
        let engine = StorageEngine(
            configuration: StorageEngineConfiguration(),
            scanner: ExplainCommandScannerStub(behavior: .success(result)),
            resultIdentifier: { ExplainCommandFixtures.intelligenceID },
            currentDate: { ExplainCommandFixtures.generatedAt },
            customRulesDirectory: directory.url.appendingPathComponent("custom"),
            rulePacksDirectory: directory.url,
            currentOwlyVersion: "1.0.0"
        )

        let analysis = try waitForCLIResult {
            try await engine.analyze(path: URL(fileURLWithPath: result.root.path))
        }
        let matchedRule = try XCTUnwrap(analysis.intelligenceResult.analyses.first?.matchedRule)

        XCTAssertEqual(matchedRule.id, "pack_application")
        XCTAssertEqual(matchedRule.source, .rulePack)
        XCTAssertEqual(matchedRule.sourceIdentifier, "owly-rules-application")
        XCTAssertEqual(analysis.ruleRuntimeReport?.packReport?.packRuleCount, 1)
    }

    private func runCLI(
        packsDirectory: URL,
        arguments: [String]
    ) throws -> CLIExecution {
        let cli = OwlyCLI(
            context: CLIContext(
                configuration: CLIConfiguration(colorMode: .never),
                engine: makeEngine(packsDirectory: packsDirectory)
            )
        )
        return try waitForCLIResult {
            await cli.run(arguments: arguments)
        }
    }

    private func makeEngine(packsDirectory: URL) -> StorageEngine {
        StorageEngine(
            configuration: StorageEngineConfiguration(),
            scanner: UnusedPackScanner(),
            customRulesDirectory: packsDirectory.appendingPathComponent("custom"),
            rulePacksDirectory: packsDirectory,
            currentOwlyVersion: "1.0.0"
        )
    }
}

private actor UnusedPackScanner: FileSystemScannerProtocol {
    func scan(
        at rootURL: URL,
        configuration: ScannerConfiguration,
        cancellation: ScannerCancellation,
        progress: ScannerProgressHandler?
    ) async throws -> ScanResult {
        throw ScannerError.itemNotFound(path: rootURL.path)
    }
}

private final class CLIPackTestDirectory {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("OwlyCLIPacks-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    @discardableResult
    func createPack(
        directory: String,
        id: String,
        name: String,
        minimumOwlyVersion: String,
        ruleID: String,
        path: String? = nil
    ) throws -> URL {
        let pack = url.appendingPathComponent(directory, isDirectory: true)
        let rules = pack.appendingPathComponent("rules", isDirectory: true)
        try FileManager.default.createDirectory(at: rules, withIntermediateDirectories: true)
        try Data(
            """
            {
              "schemaVersion": 1,
              "id": "\(id)",
              "name": "\(name)",
              "version": "1.0.0",
              "description": "CLI test pack.",
              "author": "Owly Tests",
              "license": "MIT",
              "homepage": "https://example.com/\(id)",
              "minimumOwlyVersion": "\(minimumOwlyVersion)"
            }
            """.utf8
        ).write(to: pack.appendingPathComponent("manifest.json"))
        try Data(
            """
            id: \(ruleID)
            match:
              path: \(path ?? "/packs/\(ruleID)")
            recommendation: safe
            """.utf8
        ).write(to: rules.appendingPathComponent("rule.yaml"))
        return pack
    }
}
