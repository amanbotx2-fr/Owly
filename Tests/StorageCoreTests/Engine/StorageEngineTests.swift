import Foundation
import XCTest

@testable import StorageCore

final class StorageEngineTests: XCTestCase {
    func testConstructionPreservesImmutableConfiguration() throws {
        let configuration = StorageEngineConfiguration(
            scannerConfiguration: ScannerConfiguration(
                maximumDepth: 3,
                followSymlinks: true,
                includeHiddenFiles: true,
                maximumConcurrentTasks: 2
            ),
            ruleSource: .provided([])
        )
        let engine = StorageEngine(configuration: configuration)
        let decoded = try JSONDecoder().decode(
            StorageEngineConfiguration.self,
            from: JSONEncoder().encode(configuration)
        )

        XCTAssertEqual(engine.configuration, configuration)
        XCTAssertEqual(decoded, configuration)
        XCTAssertEqual(Set([configuration, decoded]).count, 1)
    }

    func testAnalyzeOrchestratesEveryExistingEngineLayer() throws {
        let fixture = makeScanResult()
        let scanner = ScannerStub(behavior: .success(fixture))
        let rule = RuleFixtures.ruleFile(
            id: "alpha-rule",
            application: "Alpha Tool",
            owner: "Owly Tests",
            category: .buildArtifact,
            purpose: "Stores reproducible test products.",
            explanation: "Alpha Tool recreates these products.",
            riskLevel: .safe,
            cleanupStrategy: "Remove selected products.",
            confidence: 0.95,
            safeToDelete: true,
            pathPatterns: ["/root/alpha"]
        ).rule
        let scannerConfiguration = ScannerConfiguration(
            maximumDepth: 4,
            includeHiddenFiles: true,
            maximumConcurrentTasks: 3
        )
        let engine = makeEngine(
            scanner: scanner,
            scannerConfiguration: scannerConfiguration,
            rules: [rule]
        )

        let analysis = try waitForAsyncResult {
            try await engine.analyze(
                path: URL(fileURLWithPath: "/root")
            )
        }
        let receivedConfigurations = try waitForAsyncResult {
            await scanner.receivedConfigurations()
        }

        XCTAssertEqual(analysis.scanResult, fixture)
        XCTAssertEqual(
            receivedConfigurations,
            [scannerConfiguration]
        )
        XCTAssertEqual(analysis.intelligenceResult.id, EngineFixtures.intelligenceID)
        XCTAssertEqual(analysis.intelligenceResult.scanResultID, fixture.id)
        XCTAssertEqual(analysis.intelligenceResult.generatedAt, EngineFixtures.generatedAt)
        XCTAssertEqual(analysis.intelligenceResult.analyses.map(\.matchedPath), ["/root/alpha"])
        XCTAssertEqual(
            analysis.intelligenceResult.analyses.first?.ownership.application,
            "Alpha Tool"
        )
        XCTAssertEqual(
            analysis.intelligenceResult.analyses.first?.estimatedRecoverableBytes,
            25
        )
    }

    func testNoRulesProducesUnexplainedPathsWithoutFailure() throws {
        let fixture = makeScanResult()
        let engine = makeEngine(
            scanner: ScannerStub(behavior: .success(fixture)),
            rules: []
        )

        let analysis = try waitForAsyncResult {
            try await engine.analyze(
                path: URL(fileURLWithPath: "/root")
            )
        }

        XCTAssertEqual(analysis.intelligenceResult.analyses, [])
        XCTAssertEqual(
            analysis.intelligenceResult.unexplainedPaths,
            TreeFixtures.depthFirstPaths
        )
    }

    func testScannerFailureIsMappedWithoutExposingRawErrors() {
        let scanner = ScannerStub(
            behavior: .failure(.permissionDenied(path: "/protected"))
        )
        let engine = makeEngine(scanner: scanner, rules: [])

        do {
            _ = try waitForAsyncResult {
                try await engine.analyze(
                    path: URL(fileURLWithPath: "/protected")
                )
            }
            XCTFail("Expected analysis to fail.")
        } catch {
            XCTAssertEqual(
                error as? StorageEngineError,
                .scanner(.permissionDenied(path: "/protected"))
            )
        }
    }

    func testInvalidProvidedRuleMapsCompilationError() {
        let invalidRule = Rule(
            id: "invalid",
            name: "Invalid",
            pathPatterns: [],
            owner: "Owly Tests",
            purpose: "Tests typed errors.",
            explanation: "This rule is intentionally inconsistent.",
            riskLevel: .review
        )
        let engine = makeEngine(
            scanner: ScannerStub(behavior: .success(makeScanResult())),
            rules: [invalidRule]
        )

        do {
            _ = try waitForAsyncResult {
                try await engine.analyze(
                    path: URL(fileURLWithPath: "/root")
                )
            }
            XCTFail("Expected analysis to fail.")
        } catch {
            XCTAssertEqual(
                error as? StorageEngineError,
                .ruleCompilation(.missingPathPatterns(ruleID: "invalid"))
            )
        }
    }

    func testRepeatedAnalysisAndCodableOutputAreDeterministic() throws {
        let fixture = makeScanResult()
        let engine = makeEngine(
            scanner: ScannerStub(behavior: .success(fixture)),
            rules: []
        )

        let first = try waitForAsyncResult {
            try await engine.analyze(
                path: URL(fileURLWithPath: "/root")
            )
        }
        let second = try waitForAsyncResult {
            try await engine.analyze(
                path: URL(fileURLWithPath: "/root")
            )
        }
        let decoded = try JSONDecoder().decode(
            StorageAnalysis.self,
            from: JSONEncoder().encode(first)
        )

        XCTAssertEqual(first, second)
        XCTAssertEqual(first, decoded)
        XCTAssertEqual(Set([first, second, decoded]).count, 1)
    }

    func testBundledCustomRulesAreLoadedOnceAndUsedByExistingPipeline() throws {
        let directory = try RuleTestDirectory()
        try directory.write(
            Data(
                """
                id: custom-alpha
                match:
                  path: /root/alpha
                recommendation: safe
                confidence: 96
                reason: A user-defined reproducible cache.
                """.utf8
            ),
            to: "custom.yaml"
        )
        let fixture = makeScanResult()
        let engine = StorageEngine(
            configuration: StorageEngineConfiguration(),
            scanner: ScannerStub(behavior: .success(fixture)),
            resultIdentifier: { EngineFixtures.intelligenceID },
            currentDate: { EngineFixtures.generatedAt },
            customRulesDirectory: directory.url
        )

        try directory.write(
            Data("disable: custom-alpha".utf8),
            to: "custom.yaml"
        )

        let analysis = try waitForAsyncResult {
            try await engine.analyze(path: URL(fileURLWithPath: "/root"))
        }
        let resolved = try XCTUnwrap(analysis.intelligenceResult.analyses.first)

        XCTAssertEqual(resolved.matchedRule.id, "custom-alpha")
        XCTAssertEqual(resolved.matchedRule.source, .custom)
        XCTAssertEqual(resolved.confidence, 0.96)
        XCTAssertEqual(analysis.ruleRuntimeReport?.customRuleCount, 1)
        XCTAssertEqual(try engine.ruleRuntimeReport().loadedFiles, ["custom.yaml"])
    }
}

private extension StorageEngineTests {
    enum EngineFixtures {
        static let scanID = ModelFixtures.identifier(30)
        static let intelligenceID = ModelFixtures.identifier(31)
        static let generatedAt = Date(timeIntervalSince1970: 1_760_000_000)
    }

    func makeScanResult() -> ScanResult {
        ScanResult(
            id: EngineFixtures.scanID,
            root: TreeFixtures.sampleRoot(),
            summary: StorageSummary(
                totalCapacityInBytes: 1_000,
                usedCapacityInBytes: 600,
                freeCapacityInBytes: 400,
                scannedSizeInBytes: 85,
                fileCount: 6,
                folderCount: 3
            ),
            startedAt: EngineFixtures.generatedAt.addingTimeInterval(-1),
            completedAt: EngineFixtures.generatedAt,
            durationInSeconds: 1
        )
    }

    func makeEngine(
        scanner: ScannerStub,
        scannerConfiguration: ScannerConfiguration = ScannerConfiguration(),
        rules: [Rule]
    ) -> StorageEngine {
        StorageEngine(
            configuration: StorageEngineConfiguration(
                scannerConfiguration: scannerConfiguration,
                ruleSource: .provided(rules)
            ),
            scanner: scanner,
            resultIdentifier: { EngineFixtures.intelligenceID },
            currentDate: { EngineFixtures.generatedAt }
        )
    }
}

private actor ScannerStub: FileSystemScannerProtocol {
    enum Behavior: Sendable {
        case success(ScanResult)
        case failure(ScannerError)
    }

    private let behavior: Behavior
    private var configurations: [ScannerConfiguration] = []

    init(behavior: Behavior) {
        self.behavior = behavior
    }

    func scan(
        at rootURL: URL,
        configuration: ScannerConfiguration,
        cancellation: ScannerCancellation,
        progress: ScannerProgressHandler?
    ) async throws -> ScanResult {
        configurations.append(configuration)

        switch behavior {
        case .success(let result):
            return result
        case .failure(let error):
            throw error
        }
    }

    func receivedConfigurations() -> [ScannerConfiguration] {
        configurations
    }
}
