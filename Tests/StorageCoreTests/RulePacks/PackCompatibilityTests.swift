import XCTest

@testable import StorageCore

final class PackCompatibilityTests: XCTestCase {
    func testSemanticVersionCompatibilityIsDeterministic() {
        let compatibility = PackCompatibility()

        XCTAssertEqual(
            compatibility.status(
                minimumOwlyVersion: "1.0.0",
                currentOwlyVersion: "1.0.0"
            ),
            .compatible
        )
        XCTAssertEqual(
            compatibility.status(
                minimumOwlyVersion: "2.3.0",
                currentOwlyVersion: "2.2.9"
            ),
            .incompatible
        )
        XCTAssertEqual(
            compatibility.status(
                minimumOwlyVersion: "2.0.0-beta.1",
                currentOwlyVersion: "2.0.0"
            ),
            .compatible
        )
        XCTAssertNil(
            compatibility.status(
                minimumOwlyVersion: "2",
                currentOwlyVersion: "2.0.0"
            )
        )
    }

    func testMalformedSemanticVersionIdentifiersAreRejected() {
        let compatibility = PackCompatibility()

        for version in ["1.0.0-", "1.0.0-alpha.", "1.0.0-.alpha", "1.0.0+build."] {
            XCTAssertFalse(
                compatibility.isValidSemanticVersion(version),
                "Expected malformed semantic version to be rejected: \(version)"
            )
        }
    }

    func testManifestRoundTripDoesNotPersistUnknownFields() throws {
        let data = Data(
            """
            {
              "schemaVersion": 1,
              "id": "owly-rules-test",
              "name": "Test",
              "version": "1.0.0",
              "description": "Test rules.",
              "author": "Owly Tests",
              "license": "MIT",
              "homepage": "https://example.com",
              "minimumOwlyVersion": "1.0.0",
              "futureMetadata": true
            }
            """.utf8
        )

        let manifest = try JSONDecoder().decode(PackManifest.self, from: data)
        let encoded = try JSONEncoder().encode(manifest)
        let object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: encoded) as? [String: Any]
        )

        XCTAssertEqual(manifest.unknownFields, ["futureMetadata"])
        XCTAssertNil(object["futureMetadata"])
    }

    func testRuntimeReportDecodesWithoutPackMetadataForBackwardCompatibility() throws {
        let data = Data(
            """
            {
              "builtInRuleCount": 159,
              "customRuleCount": 0,
              "overrideCount": 0,
              "disabledCount": 0,
              "loadedFiles": [],
              "diagnostics": [],
              "customRuleDirectory": "/Users/test/.config/owly/rules"
            }
            """.utf8
        )

        let report = try JSONDecoder().decode(RuleRuntimeReport.self, from: data)

        XCTAssertNil(report.packReport)
        XCTAssertFalse(report.hasExternalActivity)
    }
}
