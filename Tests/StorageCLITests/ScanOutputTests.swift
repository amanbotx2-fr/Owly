import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class ScanOutputTests: XCTestCase {
    func testScanSchemaRoundTripsWithoutLosingVersionedFields() throws {
        let output = makeOutput()
        let data = try JSONEncoder().encode(output)
        let decoded = try JSONDecoder().decode(ScanCommandOutput.self, from: data)
        let payload = OutputPayload.scan(output)
        let decodedPayload = try JSONDecoder().decode(
            OutputPayload.self,
            from: JSONEncoder().encode(payload)
        )

        XCTAssertEqual(decoded, output)
        XCTAssertEqual(decodedPayload, payload)
        XCTAssertEqual(output.schemaVersion, ScanCommandOutput.currentSchemaVersion)
        XCTAssertEqual(ScanRiskOutput.allCases, [.none, .safe, .review, .critical])
    }

    func testPrettyJSONUsesTypedPayloadAndStableIndentation() throws {
        let document = OutputDocument(
            status: .success,
            message: "terminal",
            payload: .scan(makeOutput())
        )

        let output = try JSONPrinter(prettyPrinted: true).render(document)

        XCTAssertTrue(output.contains("\n"))
        XCTAssertTrue(output.contains(#""schemaVersion" : 1"#))
        XCTAssertTrue(output.contains(#""analysisSeconds" : 1.25"#))
        XCTAssertFalse(output.contains(#""message""#))
        XCTAssertEqual(
            try JSONDecoder().decode(
                ScanCommandOutput.self,
                from: Data(output.utf8)
            ),
            makeOutput()
        )
    }

    func testTerminalFormatterProducesStableNormalQuietAndVerboseForms() {
        let formatter = ScanTerminalFormatter()
        let output = makeOutput()

        let normal = formatter.render(output, verbosity: .normal)
        let quiet = formatter.render(output, verbosity: .quiet)
        let verbose = formatter.render(output, verbosity: .verbose)

        XCTAssertTrue(normal.hasPrefix("Owly Scan\n✓ Analysis complete"))
        XCTAssertTrue(normal.contains("Path"))
        XCTAssertTrue(normal.contains("/fixture"))
        XCTAssertTrue(normal.contains("Highest risk"))
        XCTAssertTrue(normal.contains("Review"))
        XCTAssertFalse(quiet.contains("\n"))
        XCTAssertTrue(quiet.contains("highest-risk=review"))
        XCTAssertTrue(verbose.hasPrefix(normal))
        XCTAssertTrue(verbose.contains("Volume free"))
        XCTAssertTrue(verbose.contains("250 B"))
        XCTAssertEqual(
            formatter.render(output, verbosity: .normal),
            normal
        )
    }

    func testByteAndDurationFormattingIsLocaleIndependent() {
        XCTAssertEqual(CLIValueFormatter.bytes(0), "0 B")
        XCTAssertEqual(CLIValueFormatter.bytes(1_024), "1.0 KiB")
        XCTAssertEqual(CLIValueFormatter.bytes(1_572_864), "1.5 MiB")
        XCTAssertEqual(CLIValueFormatter.duration(0.75), "750 ms")
        XCTAssertEqual(CLIValueFormatter.duration(1.25), "1.25 s")
        XCTAssertEqual(CLIValueFormatter.duration(-1), "0 ms")
        XCTAssertEqual(CLIValueFormatter.count(1_349_203), "1,349,203")
        XCTAssertEqual(CLIValueFormatter.count(-1_000), "-1,000")
    }

    private func makeOutput() -> ScanCommandOutput {
        ScanCommandOutput(
            path: "/fixture",
            durations: ScanDurationOutput(
                analysisSeconds: 1.25,
                scanSeconds: 0.75
            ),
            storage: ScanStorageOutput(
                logicalBytes: 150,
                recoverableBytes: 100,
                volumeCapacityBytes: 1_000,
                volumeUsedBytes: 750,
                volumeFreeBytes: 250
            ),
            nodes: ScanNodeOutput(
                total: 4,
                files: 2,
                folders: 2,
                analyzed: 1,
                unexplained: 3
            ),
            recommendations: ScanRecommendationOutput(
                total: 2,
                keep: 0,
                review: 1,
                safeToClean: 1,
                requiresManualVerification: 0,
                systemManaged: 0
            ),
            highestRisk: .review
        )
    }
}
