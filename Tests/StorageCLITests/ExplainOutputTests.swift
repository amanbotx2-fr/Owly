import StorageCore
import XCTest

@testable import StorageCLI

final class ExplainOutputTests: XCTestCase {
    func testExplainSchemaAndTypedPayloadRoundTrip() throws {
        let output = makeClassifiedOutput()
        let encoded = try JSONEncoder().encode(output)
        let decoded = try JSONDecoder().decode(
            ExplainCommandOutput.self,
            from: encoded
        )
        let payload = OutputPayload.explain(output)
        let decodedPayload = try JSONDecoder().decode(
            OutputPayload.self,
            from: JSONEncoder().encode(payload)
        )

        XCTAssertEqual(decoded, output)
        XCTAssertEqual(decodedPayload, payload)
        XCTAssertEqual(output.schemaVersion, ExplainCommandOutput.currentSchemaVersion)
        XCTAssertEqual(ExplainStatus.allCases, [.classified, .unknown])
        XCTAssertEqual(
            ExplainConfidenceLevel.allCases,
            [.high, .medium, .low]
        )
        XCTAssertEqual(
            ExplainRecommendationKind.allCases,
            [.keep, .safeToClean, .requiresReview, .systemManaged]
        )
    }

    func testPrettyJSONUsesStandaloneExplainPayload() throws {
        let output = makeClassifiedOutput()
        let document = OutputDocument(
            status: .success,
            message: "terminal",
            payload: .explain(output)
        )

        let rendered = try JSONPrinter(prettyPrinted: true).render(document)

        XCTAssertTrue(rendered.contains("\n"))
        XCTAssertTrue(rendered.contains(#""schemaVersion" : 1"#))
        XCTAssertTrue(rendered.contains(#""status" : "classified""#))
        XCTAssertFalse(rendered.contains("\n  \"message\""))
        XCTAssertEqual(
            try JSONDecoder().decode(
                ExplainCommandOutput.self,
                from: Data(rendered.utf8)
            ),
            output
        )
    }

    func testTerminalFormatterProducesStableNormalQuietAndVerboseForms() {
        let output = makeClassifiedOutput()
        let formatter = ExplainTerminalFormatter()

        let normal = formatter.render(output, verbosity: .normal)
        let quiet = formatter.render(output, verbosity: .quiet)
        let verbose = formatter.render(output, verbosity: .verbose)

        XCTAssertTrue(normal.hasPrefix("Owly Explain\n✓ Classified as safe"))
        XCTAssertTrue(normal.contains("Path"))
        XCTAssertTrue(normal.contains("/known"))
        XCTAssertTrue(normal.contains("Application"))
        XCTAssertTrue(normal.contains("Xcode"))
        XCTAssertFalse(normal.contains("Confidence"))
        XCTAssertFalse(quiet.contains("\n"))
        XCTAssertTrue(quiet.contains("classification=classified"))
        XCTAssertTrue(verbose.hasPrefix(normal))
        XCTAssertTrue(verbose.contains("Confidence"))
        XCTAssertTrue(verbose.contains("High (95.00%)"))
        XCTAssertTrue(verbose.contains("Matched rule"))
        XCTAssertTrue(verbose.contains("xcode-derived-data"))
        XCTAssertEqual(formatter.render(output, verbosity: .verbose), verbose)
    }

    func testUnknownFormatterNeverInventsClassificationOrRecovery() {
        let output = ExplainCommandOutput(
            path: "/unknown",
            status: .unknown,
            classification: nil,
            explanation: ExplainExplanationOutput(
                summary: "No matching rule was found for the requested path.",
                purpose: nil,
                cleanupStrategy: nil,
                source: .classificationStatus
            ),
            confidence: nil,
            risk: nil,
            recommendations: [],
            recoverableStorage: ExplainRecoverableStorageOutput(
                availability: .unavailable,
                bytes: nil
            ),
            matchedRule: nil,
            unknownReason: "No matching rule was found for the requested path."
        )

        let normal = ExplainTerminalFormatter().render(output, verbosity: .normal)
        let verbose = ExplainTerminalFormatter().render(output, verbosity: .verbose)

        XCTAssertTrue(normal.contains("Classification"))
        XCTAssertTrue(normal.contains("Unknown"))
        XCTAssertTrue(normal.contains("Deletion safety"))
        XCTAssertTrue(normal.contains("Recommendation"))
        XCTAssertTrue(normal.contains("Unavailable"))
        XCTAssertTrue(verbose.contains("Confidence"))
        XCTAssertTrue(verbose.contains("Risk"))
        XCTAssertTrue(verbose.contains("Recoverable storage"))
        XCTAssertTrue(verbose.contains("Matched rule"))
        XCTAssertTrue(verbose.contains("None"))
        XCTAssertFalse(verbose.contains("Application"))
    }

    private func makeClassifiedOutput() -> ExplainCommandOutput {
        ExplainCommandOutput(
            path: "/known",
            status: .classified,
            classification: ExplainClassificationOutput(
                application: "Xcode",
                category: .buildArtifact,
                ownership: "Apple",
                deletionSafety: .safeToDelete
            ),
            explanation: ExplainExplanationOutput(
                summary: "Xcode generated this data.",
                purpose: "Supports builds.",
                cleanupStrategy: "Remove when idle.",
                source: .ruleMetadata
            ),
            confidence: ExplainConfidenceOutput(value: 0.95, level: .high),
            risk: .safe,
            recommendations: [
                ExplainRecommendationOutput(
                    kind: .safeToClean,
                    title: "Safe to clean"
                )
            ],
            recoverableStorage: ExplainRecoverableStorageOutput(
                availability: .available,
                bytes: 4_096
            ),
            matchedRule: ExplainMatchedRuleOutput(
                identifier: "xcode-derived-data",
                source: .declarativeRule,
                matchType: nil
            ),
            unknownReason: nil
        )
    }
}
