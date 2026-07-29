import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class SearchCommandTests: XCTestCase {
    func testExactNamePrefixAndSubstringMatchesUseStableRelevanceOrder() throws {
        let output = try executeOutput(arguments: ["search", "docker"])

        XCTAssertEqual(
            output.results.map(\.path),
            [
                "/workspace/Docker",
                "/workspace/Alpha",
                "/workspace/docker-data",
                "/workspace/DockerNotes",
                "/workspace/tools/mydockerarchive",
            ]
        )
        XCTAssertEqual(
            output.results.map(\.relevance),
            [.exactName, .prefix, .prefix, .prefix, .substring]
        )
    }

    func testSearchIsCaseInsensitiveAcrossNamesAndApplications() throws {
        let lowercase = try executeOutput(arguments: ["search", "docker"])
        let uppercase = try executeOutput(arguments: ["search", "DoCkEr"])

        XCTAssertEqual(
            lowercase.results.map(\.path),
            uppercase.results.map(\.path)
        )
        XCTAssertEqual(uppercase.query, "DoCkEr")
    }

    func testPartialCategorySearchUsesHumanReadableCategoryText() throws {
        let output = try executeOutput(arguments: ["search", "build artifact"])

        XCTAssertEqual(output.totalResults, 1)
        XCTAssertEqual(output.results.first?.path, "/workspace/Zeta")
        XCTAssertEqual(output.results.first?.application, "Xcode")
        XCTAssertEqual(output.results.first?.category, .buildArtifact)
        XCTAssertEqual(output.results.first?.relevance, .prefix)
    }

    func testUnknownQueryReturnsSuccessfulEmptyResultSet() throws {
        let output = try executeOutput(arguments: ["search", "not-present"])

        XCTAssertEqual(output.totalResults, 0)
        XCTAssertEqual(output.results, [])
    }

    func testKnownAndUnknownNodesPreserveAvailableMetadata() throws {
        let output = try executeOutput(arguments: ["search", "dockernotes"])
        let result = try XCTUnwrap(output.results.first)

        XCTAssertEqual(result.nodeKind, .file)
        XCTAssertNil(result.application)
        XCTAssertNil(result.category)
        XCTAssertNil(result.ownership)
        XCTAssertEqual(result.recommendations, [])
        XCTAssertNil(result.risk)
        XCTAssertNil(result.recoverableBytes)
        XCTAssertNil(result.explanation)
        XCTAssertNil(result.confidence)
        XCTAssertNil(result.deletionSafety)
    }

    func testJSONOutputMatchesStableVersionOneSnapshot() throws {
        let execution = try execute(arguments: [
            "search",
            "docker-data",
            "--json",
        ])

        XCTAssertEqual(execution.exitCode, .success)
        let expectedJSON = [
            #"{"command":"search","filters":{},"query":"docker-data","results":[{"application":"#,
            #""Docker Desktop","category":"cache","confidence":0.95,"deletionSafety":"#,
            #""safe-to-delete","explanation":"Docker generated this reproducible cache data.","#,
            #""name":"docker-data","nodeKind":"folder","ownership":"Docker Inc.","path":"#,
            #""/workspace/docker-data","recommendations":["safe-to-clean"],"recoverableBytes":400,"#,
            #""relevance":"exact-name","risk":"safe"}],"rootPath":"/workspace","schemaVersion":1,"#,
            #""totalResults":1}"#,
        ].joined()
        XCTAssertEqual(execution.output, expectedJSON)
    }

    func testTerminalOutputUsesCompactResultList() throws {
        let execution = try execute(arguments: [
            "search",
            "docker-data",
            "--no-color",
        ])

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.hasPrefix("Owly Search\n✓ 1 result"))
        XCTAssertTrue(execution.output.contains("Query"))
        XCTAssertTrue(execution.output.contains("docker-data"))
        XCTAssertTrue(execution.output.contains("Results"))
        XCTAssertTrue(execution.output.contains("1"))
        XCTAssertTrue(
            execution.output.contains("1. docker-data")
        )
        XCTAssertTrue(execution.output.contains("Path: /workspace/docker-data"))
        XCTAssertTrue(execution.output.contains("Docker Desktop · Cache · Docker Inc."))
        XCTAssertTrue(execution.output.contains("Safe to clean · Risk Safe"))
        XCTAssertTrue(execution.output.contains("400 B recoverable"))
        XCTAssertFalse(execution.output.contains("Explanation"))
    }

    func testVerboseOutputIncludesExistingIntelligenceDetails() throws {
        let execution = try execute(arguments: [
            "search",
            "docker-data",
            "--verbose",
        ])

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("Result 1"))
        XCTAssertTrue(
            execution.output.contains(
                "Docker generated this reproducible cache data."
            )
        )
        XCTAssertTrue(execution.output.contains("Confidence"))
        XCTAssertTrue(execution.output.contains("High (95.00%)"))
        XCTAssertTrue(execution.output.contains("Deletion safety"))
        XCTAssertTrue(execution.output.contains("Safe to delete"))
        XCTAssertTrue(execution.output.contains("Recoverable bytes"))
        XCTAssertTrue(execution.output.contains("400"))
    }

    func testEveryFilterUsesExistingMetadata() throws {
        let risk = try executeOutput(arguments: ["search", "workspace", "--risk", "safe"])
        let recommendation = try executeOutput(arguments: [
            "search",
            "workspace",
            "--recommendation",
            "safe-to-clean",
        ])
        let owner = try executeOutput(arguments: [
            "search",
            "workspace",
            "--owner",
            "CKER i",
        ])
        let category = try executeOutput(arguments: [
            "search",
            "workspace",
            "--category",
            "cache",
        ])

        XCTAssertEqual(risk.results.map(\.path), ["/workspace/docker-data", "/workspace/Zeta"])
        XCTAssertEqual(
            recommendation.results.map(\.path),
            ["/workspace/docker-data", "/workspace/Zeta"]
        )
        XCTAssertEqual(
            owner.results.map(\.path),
            ["/workspace/Alpha", "/workspace/Docker", "/workspace/docker-data"]
        )
        XCTAssertEqual(category.results.map(\.path), ["/workspace/docker-data"])
    }

    func testCombinedFiltersUseAndSemantics() throws {
        let combined = try executeOutput(arguments: [
            "search",
            "workspace",
            "--risk",
            "safe",
            "--recommendation",
            "safe-to-clean",
            "--owner",
            "docker",
            "--category",
            "cache",
        ])

        XCTAssertEqual(combined.results.map(\.path), ["/workspace/docker-data"])
        XCTAssertEqual(
            combined.filters,
            SearchFiltersOutput(
                risk: .safe,
                recommendation: .safeToClean,
                owner: "docker",
                category: .cache
            )
        )
    }

    func testRepeatedSearchIsDeterministic() throws {
        let scanner = SearchCommandScannerStub(
            behavior: .success(SearchCommandFixtures.scanResult())
        )
        let cli = makeSearchCLI(scanner: scanner)

        let first = try execute(cli, arguments: ["search", "docker", "--json"])
        let second = try execute(cli, arguments: ["search", "docker", "--json"])

        XCTAssertEqual(first, second)
    }

    func testSearchAnalyzesInjectedCurrentDirectoryExactlyOnce() throws {
        let scanner = SearchCommandScannerStub(
            behavior: .success(SearchCommandFixtures.scanResult())
        )
        let currentDirectory = URL(
            fileURLWithPath: SearchCommandFixtures.rootPath,
            isDirectory: true
        )
        let cli = makeSearchCLI(
            scanner: scanner,
            currentDirectory: currentDirectory
        )

        let execution = try execute(cli, arguments: ["search", "docker"])
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(receivedURLs.map(\.path), [SearchCommandFixtures.rootPath])
    }

    func testMissingAndWhitespaceQueriesReturnUsageWithoutAnalysis() throws {
        let scanner = SearchCommandScannerStub(
            behavior: .success(SearchCommandFixtures.scanResult())
        )
        let cli = makeSearchCLI(scanner: scanner)

        let missing = try execute(cli, arguments: ["search"])
        let whitespace = try execute(cli, arguments: ["search", "   "])
        let receivedURLs = try waitForCLIResult {
            await scanner.receivedURLs()
        }

        XCTAssertEqual(missing.exitCode, .usage)
        XCTAssertTrue(missing.output.contains("Missing expected argument '<query>'"))
        XCTAssertEqual(whitespace.exitCode, .usage)
        XCTAssertTrue(whitespace.output.contains("The Search query cannot be empty."))
        XCTAssertEqual(receivedURLs, [])
    }

    func testPermissionFailureUsesExistingTypedCLIError() throws {
        let scanner = SearchCommandScannerStub(
            behavior: .failure(.permissionDenied(path: "/workspace"))
        )
        let cli = makeSearchCLI(scanner: scanner)

        let execution = try execute(
            cli,
            arguments: ["search", "docker", "--json"]
        )

        XCTAssertEqual(execution.exitCode, .noPermission)
        XCTAssertEqual(
            execution.output,
            #"{"fields":{"exitCode":"77"},"message":"Permission was denied while reading: "#
                + #"/workspace","status":"failure"}"#
        )
        XCTAssertFalse(execution.output.contains("ScannerError"))
    }
}

private extension SearchCommandTests {
    func execute(arguments: [String]) throws -> CLIExecution {
        let scanner = SearchCommandScannerStub(
            behavior: .success(SearchCommandFixtures.scanResult())
        )
        return try execute(
            makeSearchCLI(scanner: scanner),
            arguments: arguments
        )
    }

    func execute(
        _ cli: OwlyCLI,
        arguments: [String]
    ) throws -> CLIExecution {
        try waitForCLIResult {
            await cli.run(arguments: arguments)
        }
    }

    func executeOutput(arguments: [String]) throws -> SearchCommandOutput {
        let execution = try execute(arguments: arguments + ["--json"])

        XCTAssertEqual(execution.exitCode, .success)
        return try JSONDecoder().decode(
            SearchCommandOutput.self,
            from: Data(execution.output.utf8)
        )
    }
}
