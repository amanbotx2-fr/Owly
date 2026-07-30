import Foundation
import XCTest

@testable import StorageCore

final class AIMLRulePackIntegrationTests: XCTestCase {
    private let loader = RuleLoader()

    func testEverySupportedToolResolvesFromStableStorageRoots() throws {
        let registry = try loader.loadBundledRegistry()

        for fixture in AIMLRulePackFixtures.applicationFixtures {
            let analysis = try XCTUnwrap(
                analyze(path: fixture.path, registry: registry),
                fixture.application
            )

            XCTAssertEqual(
                analysis.matchedRule.id,
                fixture.ruleID,
                fixture.application
            )
            XCTAssertEqual(
                analysis.recommendations.first?.kind,
                fixture.recommendation,
                fixture.application
            )
            XCTAssertFalse(
                analysis.explanation.summary.isEmpty,
                fixture.application
            )
            XCTAssertFalse(
                analysis.explanation.purpose.isEmpty,
                fixture.application
            )
        }
    }

    func testSafeReviewAndKeepCategoriesGenerateExpectedIntelligence() throws {
        let registry = try loader.loadBundledRegistry()

        for fixture in AIMLRulePackFixtures.classificationFixtures {
            let analysis = try XCTUnwrap(
                analyze(path: fixture.path, registry: registry),
                fixture.path
            )

            XCTAssertEqual(analysis.matchedRule.id, fixture.ruleID, fixture.path)
            XCTAssertEqual(analysis.riskLevel, fixture.riskLevel, fixture.path)
            XCTAssertEqual(
                analysis.safeToDelete,
                fixture.safeToDelete,
                fixture.path
            )
            XCTAssertEqual(
                analysis.recommendations.first?.kind,
                fixture.recommendation,
                fixture.path
            )
        }
    }

    func testSpecificRulesPreserveSafetyPrecedence() throws {
        let registry = try loader.loadBundledRegistry()

        for fixture in AIMLRulePackFixtures.precedenceFixtures {
            let tree = Tree(root: makeFile(path: fixture.path))
            let matches = RuleResolver().resolve(
                tree: tree,
                rules: registry.compiledRules
            )
            let resolution = try XCTUnwrap(
                RuleConflictResolver().resolve(
                    matches: matches,
                    rules: registry.compiledRules
                ).first,
                fixture.path
            )

            XCTAssertEqual(matches.count, 2, fixture.path)
            XCTAssertEqual(
                resolution.resolvedRuleIdentifier,
                fixture.winningRuleID,
                fixture.path
            )
            XCTAssertEqual(
                Set(resolution.discardedMatches.map(\.ruleIdentifier)),
                [fixture.discardedRuleID],
                fixture.path
            )
        }
    }

    func testConfigurationCredentialsPreferencesAndExtensionsStayProtected() throws {
        let registry = try loader.loadBundledRegistry()

        for path in AIMLRulePackFixtures.protectedPaths {
            let analysis = try XCTUnwrap(
                analyze(path: path, registry: registry),
                path
            )

            XCTAssertEqual(analysis.riskLevel, .critical, path)
            XCTAssertFalse(analysis.safeToDelete, path)
            XCTAssertEqual(analysis.recommendations.first?.kind, .keep, path)
        }
    }

    func testDownloadedModelsAlwaysRequireReview() throws {
        let registry = try loader.loadBundledRegistry()

        for path in AIMLRulePackFixtures.reviewedModelPaths {
            let analysis = try XCTUnwrap(
                analyze(path: path, registry: registry),
                path
            )

            XCTAssertEqual(analysis.riskLevel, .review, path)
            XCTAssertFalse(analysis.safeToDelete, path)
            XCTAssertEqual(analysis.recommendations.first?.kind, .review, path)
        }
    }

    func testProjectsDatasetsOutputsAndCustomRootsRemainUnknown() throws {
        let registry = try loader.loadBundledRegistry()

        for path in AIMLRulePackFixtures.unknownPaths {
            XCTAssertNil(
                try analyze(path: path, registry: registry),
                path
            )
        }
    }

    func testExplanationsDescribePurposeAndRemovalImpact() throws {
        let registry = try loader.loadBundledRegistry()
        let paths = [
            "~/.ollama/models/blobs/sha256-model",
            "~/stable-diffusion-webui/models/Lora/style.safetensors",
            "~/.cache/huggingface/xet/chunk_cache/chunk",
            "~/.open-webui/webui.db",
        ]

        for path in paths {
            let analysis = try XCTUnwrap(
                analyze(path: path, registry: registry),
                path
            )

            XCTAssertFalse(analysis.explanation.summary.isEmpty, path)
            XCTAssertFalse(analysis.explanation.purpose.isEmpty, path)
            XCTAssertFalse(
                analysis.explanation.cleanupStrategy?.isEmpty ?? true,
                path
            )
        }
    }

    func testRepeatedResolutionIsDeterministic() throws {
        let registry = try loader.loadBundledRegistry()
        let path = "~/.ollama/models/blobs/sha256-model"

        let first = try XCTUnwrap(
            analyze(path: path, registry: registry)
        )
        let second = try XCTUnwrap(
            analyze(path: path, registry: registry)
        )

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.matchedRule.id, "ollama-models")
    }

    func testStorageEngineRecognizesAbsoluteAIMLPath() throws {
        let path = "/Users/example/.ollama/logs/server.log"
        let generatedAt = Date(timeIntervalSince1970: 2_100_500_100)
        let scanResult = ScanResult(
            id: UUID(uuidString: "00000000-0000-0000-0000-00000000a701")!,
            root: makeFile(path: path),
            summary: StorageSummary(
                totalCapacityInBytes: 10_000,
                usedCapacityInBytes: 4_000,
                freeCapacityInBytes: 6_000,
                scannedSizeInBytes: 4_096,
                fileCount: 1,
                folderCount: 0
            ),
            startedAt: generatedAt.addingTimeInterval(-0.1),
            completedAt: generatedAt,
            durationInSeconds: 0.1
        )
        let engine = StorageEngine(
            configuration: StorageEngineConfiguration(ruleSource: .bundled),
            scanner: AIMLRulePackScanner(result: scanResult),
            resultIdentifier: {
                UUID(uuidString: "00000000-0000-0000-0000-00000000a702")!
            },
            currentDate: { generatedAt },
            homeDirectory: URL(
                fileURLWithPath: "/Users/example",
                isDirectory: true
            )
        )

        let analysis = try waitForAsyncResult {
            try await engine.analyze(
                path: URL(
                    fileURLWithPath: "/Users/example",
                    isDirectory: true
                )
            )
        }
        let intelligence = try XCTUnwrap(
            analysis.intelligenceResult.analyses.first
        )

        XCTAssertEqual(intelligence.matchedRule.id, "ollama-logs")
        XCTAssertEqual(intelligence.matchedPath, path)
        XCTAssertEqual(
            intelligence.recommendations.first?.kind,
            .safeToClean
        )
    }

    private func analyze(
        path: String,
        registry: RuleRegistry
    ) throws -> IntelligenceAnalysis? {
        let tree = Tree(root: makeFile(path: path))
        let matches = RuleResolver().resolve(
            tree: tree,
            rules: registry.compiledRules
        )
        let resolutions = try RuleConflictResolver().resolve(
            matches: matches,
            rules: registry.compiledRules
        )
        guard !resolutions.isEmpty else {
            return nil
        }
        let result = try IntelligenceEngine(
            resultID: UUID(
                uuidString: "00000000-0000-0000-0000-00000000a703"
            )!,
            scanResultID: UUID(
                uuidString: "00000000-0000-0000-0000-00000000a704"
            )!,
            generatedAt: Date(timeIntervalSince1970: 2_100_500_000)
        ).analyze(
            tree: tree,
            resolutions: resolutions
        )

        return result.analyses.first
    }

    private func makeFile(path: String) -> ScanNode {
        ScanNode(
            path: path,
            name: String(path.split(separator: "/").last ?? ""),
            content: .file(FileMetadata(sizeInBytes: 4_096))
        )
    }
}

private actor AIMLRulePackScanner: FileSystemScannerProtocol {
    let result: ScanResult

    init(result: ScanResult) {
        self.result = result
    }

    func scan(
        at rootURL: URL,
        configuration: ScannerConfiguration,
        cancellation: ScannerCancellation,
        progress: ScannerProgressHandler?
    ) async throws -> ScanResult {
        result
    }
}
