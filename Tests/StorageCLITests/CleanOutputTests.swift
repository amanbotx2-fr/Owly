import Foundation
import XCTest

@testable import StorageCLI

final class CleanOutputTests: XCTestCase {
    func testCleanSchemaAndTypedPayloadRoundTrip() throws {
        let output = makeDryRunOutput()
        let decoded = try JSONDecoder().decode(
            CleanCommandOutput.self,
            from: JSONEncoder().encode(output)
        )
        let payload = OutputPayload.clean(output)
        let decodedPayload = try JSONDecoder().decode(
            OutputPayload.self,
            from: JSONEncoder().encode(payload)
        )

        XCTAssertEqual(decoded, output)
        XCTAssertEqual(decodedPayload, payload)
        XCTAssertEqual(output.schemaVersion, CleanCommandOutput.currentSchemaVersion)
        XCTAssertEqual(CleanMode.allCases, [.dryRun, .apply])
        XCTAssertEqual(CleanRecommendationSelection.allCases, [.safe])
    }

    func testPrettyJSONUsesStandaloneCleanPayload() throws {
        let output = makeDryRunOutput()
        let document = OutputDocument(
            status: .success,
            message: "terminal",
            payload: .clean(output)
        )

        let rendered = try JSONPrinter(prettyPrinted: true).render(document)

        XCTAssertTrue(rendered.contains("\n"))
        XCTAssertTrue(rendered.contains(#""schemaVersion" : 1"#))
        XCTAssertTrue(rendered.contains(#""command" : "clean""#))
        XCTAssertFalse(rendered.contains("\n  \"message\""))
        XCTAssertEqual(
            try JSONDecoder().decode(
                CleanCommandOutput.self,
                from: Data(rendered.utf8)
            ),
            output
        )
    }

    func testTerminalFormatterProducesStableDryRunForms() {
        let output = makeDryRunOutput()
        let formatter = CleanTerminalFormatter()

        let normal = formatter.render(output, verbosity: .normal)
        let quiet = formatter.render(output, verbosity: .quiet)
        let verbose = formatter.render(output, verbosity: .verbose)

        XCTAssertTrue(normal.hasPrefix("Owly Clean\nMode: Dry run"))
        XCTAssertTrue(normal.contains("Planned deletions:"))
        XCTAssertTrue(normal.hasSuffix("Dry run only. No items were deleted."))
        XCTAssertEqual(
            quiet,
            "mode=dry-run root=/workspace planned=1 recoverableBytes=100"
        )
        XCTAssertTrue(verbose.hasPrefix(normal))
        XCTAssertTrue(verbose.contains("Reason: Reproducible cache."))
    }

    func testTerminalFormatterGroupsApplyResults() {
        let output = CleanCommandOutput(
            mode: .apply,
            path: "/workspace",
            recommendation: .safe,
            plan: makeDryRunOutput().plan,
            execution: CleanExecutionOutput(
                recoveredBytes: 100,
                deletedItems: [
                    CleanDeletedItemOutput(
                        path: "/workspace/cache",
                        recoveredBytes: 100
                    )
                ],
                skippedItems: [
                    CleanSkippedItemOutput(
                        path: "/workspace/stale",
                        reason: .noLongerQualifies
                    )
                ],
                failedItems: [
                    CleanFailedItemOutput(
                        path: "/workspace/failure",
                        reason: .deletionFailed
                    )
                ]
            )
        )

        let rendered = CleanTerminalFormatter().render(
            output,
            verbosity: .normal
        )

        XCTAssertTrue(rendered.contains("Deleted: 1"))
        XCTAssertTrue(rendered.contains("Skipped: 1"))
        XCTAssertTrue(rendered.contains("No longer qualifies"))
        XCTAssertTrue(rendered.contains("Failed: 1"))
        XCTAssertTrue(rendered.contains("Deletion failed"))
        XCTAssertTrue(rendered.contains("Recovered: 100 B"))
    }

    private func makeDryRunOutput() -> CleanCommandOutput {
        CleanCommandOutput(
            mode: .dryRun,
            path: "/workspace",
            recommendation: .safe,
            plan: CleanPlanOutput(
                estimatedRecoverableBytes: 100,
                items: [
                    CleanPlannedItemOutput(
                        path: "/workspace/cache",
                        reason: "Reproducible cache.",
                        risk: .safe,
                        estimatedRecoverableBytes: 100
                    )
                ]
            ),
            execution: nil
        )
    }
}
