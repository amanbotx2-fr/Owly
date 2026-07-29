import Foundation
import XCTest

@testable import StorageCLI

final class JSONReportRendererTests: XCTestCase {
    func testJSONRoundTripPreservesVersionedDocument() throws {
        let document = try ReportTestFixtures.document()
        let output = try JSONReportRenderer().render(document)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        XCTAssertEqual(
            try decoder.decode(
                ReportDocument.self,
                from: Data(output.utf8)
            ),
            document
        )
    }

    func testPrettyJSONChangesOnlyWhitespace() throws {
        let document = try ReportTestFixtures.document()
        let compact = try JSONReportRenderer().render(document)
        let pretty = try JSONReportRenderer(
            prettyPrinted: true
        ).render(document)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        XCTAssertFalse(compact.contains("\n"))
        XCTAssertTrue(pretty.contains("\n"))
        XCTAssertEqual(
            try decoder.decode(
                ReportDocument.self,
                from: Data(compact.utf8)
            ),
            try decoder.decode(
                ReportDocument.self,
                from: Data(pretty.utf8)
            )
        )
    }

    func testCompactJSONMatchesDeterministicVersionOneSnapshot() throws {
        let output = try JSONReportRenderer().render(
            ReportTestFixtures.minimalDocument()
        )
        let expected = [
            #"{"analyses":[],"command":"report","health":{"score":{"base":100,"#,
            #""penalties":{"criticalRisk":0,"diskFullness":0,"lowConfidence":0,"#,
            #""recoverableStorage":0,"reviewRequired":0,"unknownOwnership":0},"value":100},"#,
            #""status":"healthy","warnings":[]},"metadata":{"generatedAt":"#,
            #""1970-01-01T00:00:00Z","scannedPath":"/empty","title":"Owly Storage Report"},"#,
            #""recommendations":{"keep":0,"requiresReview":0,"safeToClean":0,"#,
            #""systemManaged":0,"total":0},"risks":{"critical":0,"review":0,"safe":0,"#,
            #""total":0},"schemaVersion":1,"sections":["metadata","storage-summary","#,
            #""health-summary","recommendation-summary","risk-summary","analysis-statistics","#,
            #""analyzed-nodes"],"statistics":{"analyzedNodes":0,"confidence":{"high":0,"low":0,"#,
            #""lowPercent":0,"medium":0,"total":0},"totalNodes":1,"unknownNodes":1},"storage":{"#,
            #""analyzedNodes":0,"fileCount":0,"folderCount":1,"logicalBytes":0,"#,
            #""recoverableBytes":0,"recoverablePercent":0,"unknownNodes":1,"#,
            #""unknownPercent":100,"volumeCapacityBytes":0,"volumeFreeBytes":0,"#,
            #""volumeUsedBytes":0}}"#,
        ].joined()

        XCTAssertEqual(output, expected)
    }
}
