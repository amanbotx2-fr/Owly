import StorageCore
import XCTest

@testable import StorageCLI

final class SearchOutputTests: XCTestCase {
    func testSearchSchemaAndTypedPayloadRoundTrip() throws {
        let output = makeOutput()
        let encoded = try JSONEncoder().encode(output)
        let decoded = try JSONDecoder().decode(
            SearchCommandOutput.self,
            from: encoded
        )
        let payload = OutputPayload.search(output)
        let decodedPayload = try JSONDecoder().decode(
            OutputPayload.self,
            from: JSONEncoder().encode(payload)
        )

        XCTAssertEqual(decoded, output)
        XCTAssertEqual(decodedPayload, payload)
        XCTAssertEqual(output.schemaVersion, SearchCommandOutput.currentSchemaVersion)
        XCTAssertEqual(
            SearchMatchRelevance.allCases,
            [.exactName, .prefix, .substring]
        )
        XCTAssertEqual(
            SearchRecommendationKind.allCases,
            [.keep, .safeToClean, .requiresReview, .systemManaged]
        )
    }

    func testPrettyJSONUsesStandaloneSearchPayload() throws {
        let output = makeOutput()
        let document = OutputDocument(
            status: .success,
            message: "terminal",
            payload: .search(output)
        )

        let rendered = try JSONPrinter(prettyPrinted: true).render(document)

        XCTAssertTrue(rendered.contains("\n"))
        XCTAssertTrue(rendered.contains(#""schemaVersion" : 1"#))
        XCTAssertTrue(rendered.contains(#""command" : "search""#))
        XCTAssertFalse(rendered.contains("\n  \"message\""))
        XCTAssertEqual(
            try JSONDecoder().decode(
                SearchCommandOutput.self,
                from: Data(rendered.utf8)
            ),
            output
        )
    }

    func testTerminalFormatterProducesStableNormalQuietAndVerboseForms() {
        let output = makeOutput()
        let formatter = SearchTerminalFormatter()

        let normal = formatter.render(output, verbosity: .normal)
        let quiet = formatter.render(output, verbosity: .quiet)
        let verbose = formatter.render(output, verbosity: .verbose)

        XCTAssertTrue(normal.hasPrefix("Owly Search\n✓ 1 result"))
        XCTAssertTrue(normal.contains("Root"))
        XCTAssertTrue(normal.contains("/workspace"))
        XCTAssertTrue(normal.contains("Filters"))
        XCTAssertTrue(normal.contains("risk=safe"))
        XCTAssertFalse(normal.contains("Result 1\n"))
        XCTAssertEqual(quiet, "query=docker root=/workspace results=1")
        XCTAssertTrue(verbose.hasPrefix(normal))
        XCTAssertTrue(verbose.contains("Confidence"))
        XCTAssertTrue(verbose.contains("High (95.00%)"))
        XCTAssertEqual(formatter.render(output, verbosity: .verbose), verbose)
    }

    func testEmptyOutputRendersAsSuccessWithoutResultDetails() {
        let output = SearchCommandOutput(
            rootPath: "/workspace",
            query: "unknown",
            filters: SearchFiltersOutput(),
            results: []
        )

        let normal = SearchTerminalFormatter().render(output, verbosity: .normal)
        let verbose = SearchTerminalFormatter().render(output, verbosity: .verbose)

        XCTAssertTrue(normal.contains("Results"))
        XCTAssertTrue(normal.contains("0"))
        XCTAssertTrue(normal.hasSuffix("No matching storage entries found."))
        XCTAssertEqual(verbose, normal)
    }

    private func makeOutput() -> SearchCommandOutput {
        SearchCommandOutput(
            rootPath: "/workspace",
            query: "docker",
            filters: SearchFiltersOutput(risk: .safe),
            results: [
                SearchResultOutput(
                    path: "/workspace/Docker",
                    name: "Docker",
                    nodeKind: .folder,
                    relevance: .exactName,
                    application: "Docker Desktop",
                    category: .cache,
                    ownership: "Docker Inc.",
                    recommendations: [.safeToClean],
                    risk: .safe,
                    recoverableBytes: 400,
                    explanation: "Docker generated this data.",
                    confidence: 0.95,
                    deletionSafety: .safeToDelete
                )
            ]
        )
    }
}
