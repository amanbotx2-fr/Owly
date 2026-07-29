import Foundation
import XCTest

@testable import StorageCLI

final class DoctorOutputTests: XCTestCase {
    func testDoctorSchemaAndTypedPayloadRoundTrip() throws {
        let output = makeOutput()
        let encoded = try JSONEncoder().encode(output)
        let decoded = try JSONDecoder().decode(
            DoctorCommandOutput.self,
            from: encoded
        )
        let payload = OutputPayload.doctor(output)
        let decodedPayload = try JSONDecoder().decode(
            OutputPayload.self,
            from: JSONEncoder().encode(payload)
        )

        XCTAssertEqual(decoded, output)
        XCTAssertEqual(decodedPayload, payload)
        XCTAssertEqual(output.schemaVersion, DoctorCommandOutput.currentSchemaVersion)
        XCTAssertEqual(
            DoctorHealthStatus.allCases,
            [.healthy, .needsAttention, .critical]
        )
        XCTAssertEqual(
            DoctorWarningCode.allCases,
            [
                .criticalRisk,
                .diskNearlyFull,
                .unknownOwnership,
                .lowConfidence,
                .largeRecoverableOpportunity,
                .noMatchingRules,
            ]
        )
    }

    func testPrettyJSONUsesStandaloneDoctorPayload() throws {
        let output = makeOutput()
        let document = OutputDocument(
            status: .success,
            message: "terminal",
            payload: .doctor(output)
        )

        let rendered = try JSONPrinter(prettyPrinted: true).render(document)

        XCTAssertTrue(rendered.contains("\n"))
        XCTAssertTrue(rendered.contains(#""schemaVersion" : 1"#))
        XCTAssertTrue(rendered.contains(#""overallHealth" : "needs-attention""#))
        XCTAssertFalse(rendered.contains("\n  \"message\""))
        XCTAssertEqual(
            try JSONDecoder().decode(
                DoctorCommandOutput.self,
                from: Data(rendered.utf8)
            ),
            output
        )
    }

    func testHealthScorerClampsLargePenaltySetsToZero() {
        let storage = DoctorStorageOutput(
            logicalBytes: 100,
            recoverableBytes: 100,
            recoverablePercent: 100,
            fileCount: 99,
            folderCount: 1,
            analyzedNodes: 100,
            unknownNodes: 100,
            unknownPercent: 100,
            volumeCapacityBytes: 100,
            volumeUsedBytes: 99,
            volumeFreeBytes: 1,
            volumeUsedPercent: 99
        )
        let assessment = DoctorHealthScorer().assess(
            storage: storage,
            risks: DoctorRiskSummaryOutput(
                total: 100,
                critical: 100,
                review: 0,
                safe: 0
            ),
            recommendations: DoctorRecommendationSummaryOutput(
                total: 100,
                safeToClean: 0,
                requiresReview: 100,
                keep: 0,
                systemManaged: 0
            ),
            confidence: DoctorConfidenceSummaryOutput(
                total: 100,
                high: 0,
                medium: 0,
                low: 100,
                lowPercent: 100
            )
        )

        XCTAssertEqual(assessment.status, .critical)
        XCTAssertEqual(assessment.score.value, 0)
        XCTAssertEqual(assessment.score.penalties.total, 130)
        XCTAssertEqual(assessment.score.penalties.criticalRisk, 40)
        XCTAssertEqual(assessment.score.penalties.reviewRequired, 15)
        XCTAssertEqual(assessment.score.penalties.diskFullness, 30)
    }

    func testTerminalFormatterProducesStableNormalQuietAndVerboseForms() {
        let output = makeOutput()
        let formatter = DoctorTerminalFormatter()

        let normal = formatter.render(output, verbosity: .normal)
        let quiet = formatter.render(output, verbosity: .quiet)
        let verbose = formatter.render(output, verbosity: .verbose)

        XCTAssertTrue(normal.hasPrefix("Owly Doctor\n⚠ Needs Attention"))
        XCTAssertTrue(normal.contains("Path"))
        XCTAssertTrue(normal.contains("/developer"))
        XCTAssertTrue(normal.contains("Overall"))
        XCTAssertFalse(quiet.contains("\n"))
        XCTAssertTrue(quiet.contains("health=needs-attention score=67"))
        XCTAssertTrue(verbose.hasPrefix(normal))
        XCTAssertTrue(verbose.contains("Score calculation"))
        XCTAssertEqual(
            formatter.render(output, verbosity: .verbose),
            verbose
        )
    }

    func testPercentFormattingIsLocaleIndependentAndClamped() {
        XCTAssertEqual(CLIValueFormatter.percent(0), "0.00%")
        XCTAssertEqual(CLIValueFormatter.percent(40), "40.00%")
        XCTAssertEqual(CLIValueFormatter.percent(66.666), "66.67%")
        XCTAssertEqual(CLIValueFormatter.percent(-1), "0.00%")
        XCTAssertEqual(CLIValueFormatter.percent(101), "100.00%")
    }

    private func makeOutput() -> DoctorCommandOutput {
        DoctorCommandOutput(
            path: "/developer",
            overallHealth: .needsAttention,
            healthScore: makeHealthScore(),
            durations: DoctorDurationOutput(
                analysisSeconds: 1.25,
                scanSeconds: 0.75
            ),
            storage: makeStorage(),
            risks: DoctorRiskSummaryOutput(
                total: 2,
                critical: 0,
                review: 1,
                safe: 1
            ),
            recommendations: DoctorRecommendationSummaryOutput(
                total: 2,
                safeToClean: 1,
                requiresReview: 1,
                keep: 0,
                systemManaged: 0
            ),
            confidence: DoctorConfidenceSummaryOutput(
                total: 2,
                high: 1,
                medium: 0,
                low: 1,
                lowPercent: 50
            ),
            warnings: [
                DoctorWarningOutput(
                    code: .unknownOwnership,
                    message: "2 nodes have unknown ownership."
                )
            ]
        )
    }

    private func makeHealthScore() -> DoctorHealthScoreOutput {
        DoctorHealthScoreOutput(
            base: 100,
            value: 67,
            penalties: DoctorHealthPenaltyOutput(
                criticalRisk: 0,
                reviewRequired: 3,
                unknownOwnership: 10,
                lowConfidence: 10,
                recoverableStorage: 10,
                diskFullness: 0
            )
        )
    }

    private func makeStorage() -> DoctorStorageOutput {
        DoctorStorageOutput(
            logicalBytes: 1_000,
            recoverableBytes: 400,
            recoverablePercent: 40,
            fileCount: 3,
            folderCount: 1,
            analyzedNodes: 2,
            unknownNodes: 2,
            unknownPercent: 50,
            volumeCapacityBytes: 1_000,
            volumeUsedBytes: 750,
            volumeFreeBytes: 250,
            volumeUsedPercent: 75
        )
    }
}
