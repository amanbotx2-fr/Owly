import Foundation
import XCTest

@testable import StorageCLI
@testable import StorageCore

final class ApplicationsCommandTests: XCTestCase {
    func testListOutputUsesStorageOrderingAndCompleteSummaries() throws {
        let fixture = try makeMixedCLI()
        let execution = try execute(
            fixture.cli,
            arguments: ["applications", "--no-color"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.hasPrefix("Owly Applications"))
        XCTAssertTrue(execution.output.contains("Applications detected"))
        let chromeRange = try XCTUnwrap(execution.output.range(of: "Google Chrome"))
        let xcodeRange = try XCTUnwrap(execution.output.range(of: "Xcode"))
        XCTAssertLessThan(chromeRange.lowerBound, xcodeRange.lowerBound)
        XCTAssertTrue(execution.output.contains("Total storage"))
        XCTAssertTrue(execution.output.contains("Recoverable"))
        XCTAssertTrue(execution.output.contains("Coverage"))

        let receivedURLs = try waitForCLIResult { await fixture.scanner.receivedURLs() }
        XCTAssertEqual(receivedURLs.map(\.path), ["/analytics"])
    }

    func testDetailViewUsesExistingExplainabilityAndRuleMetadata() throws {
        let fixture = try makeMixedCLI()
        let execution = try execute(
            fixture.cli,
            arguments: ["applications", "chrome", "--no-color"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("Google Chrome"))
        XCTAssertTrue(execution.output.contains("Storage Summary"))
        XCTAssertTrue(execution.output.contains("Breakdown"))
        XCTAssertTrue(execution.output.contains("Application Data"))
        XCTAssertTrue(execution.output.contains("Cache"))
        XCTAssertTrue(execution.output.contains("Rules"))
        XCTAssertTrue(execution.output.contains("chrome-cache"))
        XCTAssertTrue(execution.output.contains("Recommendation Explanations"))
        XCTAssertTrue(
            execution.output.contains("This rule supplies analytics test metadata.")
        )
    }

    func testUnknownApplicationReturnsAnEmptySuccessfulDetail() throws {
        let fixture = try makeMixedCLI()
        let execution = try execute(
            fixture.cli,
            arguments: ["applications", "not-installed", "--no-color"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("No application matched 'not-installed'."))
    }

    func testJSONOutputUsesStableVersionOneSnapshot() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.populatedResult()),
            progressSnapshots: []
        )
        let cli = makeScanCLI(
            scanner: scanner,
            rules: [ScanCommandFixtures.safeRule(path: "/fixture/cache/")]
        )
        let execution = try execute(cli, arguments: ["applications", "--json"])
        let output = try JSONDecoder().decode(
            ApplicationsCommandOutput.self,
            from: Data(execution.output.utf8)
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(output.schemaVersion, 1)
        XCTAssertEqual(output.command, "applications")
        XCTAssertEqual(output.rootPath, "/fixture")
        XCTAssertEqual(output.detectedApplications, 1)
        XCTAssertEqual(output.applications.first?.name, "Fixture Tool")
        XCTAssertEqual(output.applications.first?.totalBytes, 100)
        XCTAssertEqual(output.applications.first?.recoverableBytes, 100)
        XCTAssertEqual(stableChecksum(execution.output), 14_722_375_448_654_900_942)
    }

    func testJSONDetailSelectionIsCaseInsensitiveAndDeterministic() throws {
        let fixture = try makeMixedCLI()
        let first = try execute(
            fixture.cli,
            arguments: ["applications", "CHROME", "--json"]
        )
        let second = try execute(
            fixture.cli,
            arguments: ["applications", "chrome", "--json"]
        )
        let firstOutput = try decode(first)
        let secondOutput = try decode(second)

        XCTAssertEqual(first.exitCode, .success)
        XCTAssertEqual(firstOutput.applications.map(\.name), ["Google Chrome"])
        XCTAssertEqual(secondOutput.applications.map(\.name), ["Google Chrome"])
        XCTAssertEqual(firstOutput.applications, secondOutput.applications)
    }

    func testQuietAndJSONModesSuppressProgress() throws {
        for arguments in [
            ["applications", "--quiet", "--no-color"],
            ["applications", "--json"],
        ] {
            let progress = RecordingScanProgressWriter()
            let scanner = ScanCommandScannerStub(
                behavior: .success(ScanCommandFixtures.populatedResult())
            )
            let cli = makeScanCLI(
                scanner: scanner,
                rules: [ScanCommandFixtures.safeRule()],
                progressWriter: progress
            )

            let execution = try execute(cli, arguments: arguments)

            XCTAssertEqual(execution.exitCode, .success)
            XCTAssertEqual(progress.snapshots, [])
            XCTAssertEqual(progress.finishCount, 0)
        }
    }

    func testEmptyScanProducesNoDetectedApplications() throws {
        let scanner = ScanCommandScannerStub(
            behavior: .success(ScanCommandFixtures.emptyResult()),
            progressSnapshots: []
        )
        let cli = makeScanCLI(scanner: scanner)
        let execution = try execute(
            cli,
            arguments: ["applications", "--no-color"]
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("No applications detected."))
    }

    func testOutputBuilderUsesExactPrefixSubstringThenReportOrder() {
        let applications = [
            attribution(name: "Google Chrome", bytes: 100),
            attribution(name: "Chrome Canary", bytes: 90),
            attribution(name: "Chromium", bytes: 80),
        ]
        let report = ApplicationAttributionReport(
            rootPath: "/fixture",
            totalBytes: 270,
            unattributedBytes: 0,
            unattributedNodes: 0,
            applications: applications
        )
        let builder = ApplicationsOutputBuilder()

        XCTAssertEqual(
            builder.build(from: report, query: "Google Chrome").applications.first?.name,
            "Google Chrome"
        )
        XCTAssertEqual(
            builder.build(from: report, query: "chrome").applications.first?.name,
            "Chrome Canary"
        )
        XCTAssertEqual(
            builder.build(from: report, query: "gle chr").applications.first?.name,
            "Google Chrome"
        )
    }

    func testScanHighlightsOrderTotalAndRecoverableApplicationsIndependently() throws {
        let report = ApplicationAttributionReport(
            rootPath: "/fixture",
            totalBytes: 190,
            unattributedBytes: 0,
            unattributedNodes: 0,
            applications: [
                attribution(name: "Alpha", bytes: 100, recoverableBytes: 10),
                attribution(name: "Beta", bytes: 90, recoverableBytes: 50),
            ]
        )

        let output = AttributionSummaryFormatter().render(report)
        let top = try XCTUnwrap(output.range(of: "Top Applications"))
        let recoverable = try XCTUnwrap(
            output.range(of: "Largest Recoverable Applications")
        )
        let topSlice = output[top.lowerBound..<recoverable.lowerBound]
        let recoverableSlice = output[recoverable.lowerBound...]

        XCTAssertLessThan(
            try XCTUnwrap(topSlice.range(of: "Alpha")).lowerBound,
            try XCTUnwrap(topSlice.range(of: "Beta")).lowerBound
        )
        XCTAssertLessThan(
            try XCTUnwrap(recoverableSlice.range(of: "Beta")).lowerBound,
            try XCTUnwrap(recoverableSlice.range(of: "Alpha")).lowerBound
        )
    }

    private func execute(
        _ cli: OwlyCLI,
        arguments: [String]
    ) throws -> CLIExecution {
        try waitForCLIResult { await cli.run(arguments: arguments) }
    }

    private func decode(_ execution: CLIExecution) throws -> ApplicationsCommandOutput {
        try JSONDecoder().decode(
            ApplicationsCommandOutput.self,
            from: Data(execution.output.utf8)
        )
    }

    private func makeMixedCLI() throws -> MixedApplicationsFixture {
        let analysis = try AnalyticsFixtures.mixedAnalysis()
        var seenRules: Set<String> = []
        let rules = analysis.intelligenceResult.analyses.compactMap { item -> Rule? in
            seenRules.insert(item.matchedRule.id).inserted ? item.matchedRule : nil
        }
        let scanner = ScanCommandScannerStub(
            behavior: .success(analysis.scanResult),
            progressSnapshots: []
        )
        let engine = StorageEngine(
            configuration: StorageEngineConfiguration(ruleSource: .provided(rules)),
            scanner: scanner,
            resultIdentifier: { ScanCommandFixtures.intelligenceID },
            currentDate: { ScanCommandFixtures.generatedAt }
        )
        let context = CLIContext(
            configuration: CLIConfiguration(colorMode: .never),
            engine: engine,
            currentDirectory: URL(fileURLWithPath: "/analytics", isDirectory: true),
            progressWriter: SilentScanProgressWriter()
        )
        return MixedApplicationsFixture(
            cli: OwlyCLI(context: context),
            scanner: scanner
        )
    }

    private func attribution(
        name: String,
        bytes: UInt64,
        recoverableBytes: UInt64 = 0
    ) -> ApplicationAttribution {
        ApplicationAttribution(
            id: name,
            name: name,
            totalBytes: bytes,
            recoverableBytes: recoverableBytes,
            safeBytes: 0,
            reviewBytes: 0,
            keepBytes: bytes,
            unknownBytes: 0,
            matchedRules: [],
            matchedNodes: 1,
            unknownNodes: 0,
            storageCategories: [],
            coveragePercentage: 100
        )
    }

    private func stableChecksum(_ value: String) -> UInt64 {
        value.utf8.reduce(UInt64(14_695_981_039_346_656_037)) {
            ($0 ^ UInt64($1)) &* 1_099_511_628_211
        }
    }
}

private struct MixedApplicationsFixture {
    let cli: OwlyCLI
    let scanner: ScanCommandScannerStub
}
