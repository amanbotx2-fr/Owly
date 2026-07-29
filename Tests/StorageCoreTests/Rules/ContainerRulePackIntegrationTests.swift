import Foundation
import XCTest

@testable import StorageCore

final class ContainerRulePackIntegrationTests: XCTestCase {
    private let loader = RuleLoader()

    func testEverySupportedPlatformResolvesFromStableStorageRoots() throws {
        let registry = try loader.loadBundledRegistry()

        let fixtures =
            ContainersVirtualizationRulePackFixtures.applicationFixtures

        for fixture in fixtures {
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

        let fixtures =
            ContainersVirtualizationRulePackFixtures.classificationFixtures

        for fixture in fixtures {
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

        let fixtures =
            ContainersVirtualizationRulePackFixtures.precedenceFixtures

        for fixture in fixtures {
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

            XCTAssertEqual(
                matches.count,
                fixture.discardedRuleIDs.count + 1,
                fixture.path
            )
            XCTAssertEqual(
                resolution.resolvedRuleIdentifier,
                fixture.winningRuleID,
                fixture.path
            )
            XCTAssertEqual(
                Set(resolution.discardedMatches.map(\.ruleIdentifier)),
                fixture.discardedRuleIDs,
                fixture.path
            )
        }
    }

    func testConfigurationCredentialsAndHypervisorSettingsStayProtected() throws {
        let registry = try loader.loadBundledRegistry()

        for path in ContainersVirtualizationRulePackFixtures.protectedPaths {
            let analysis = try XCTUnwrap(
                analyze(path: path, registry: registry),
                path
            )

            XCTAssertEqual(analysis.riskLevel, .critical, path)
            XCTAssertFalse(analysis.safeToDelete, path)
            XCTAssertEqual(analysis.recommendations.first?.kind, .keep, path)
        }
    }

    func testPersistentVolumesAndVirtualDisksNeverBecomeCleanupCandidates() throws {
        let registry = try loader.loadBundledRegistry()

        let paths =
            ContainersVirtualizationRulePackFixtures.persistentStoragePaths

        for path in paths {
            let analysis = try XCTUnwrap(
                analyze(path: path, registry: registry),
                path
            )

            XCTAssertEqual(analysis.riskLevel, .review, path)
            XCTAssertFalse(analysis.safeToDelete, path)
            XCTAssertEqual(analysis.recommendations.first?.kind, .review, path)
        }
    }

    func testUserCreatedProjectsAndCustomVirtualDisksRemainUnknown() throws {
        let registry = try loader.loadBundledRegistry()

        for path in ContainersVirtualizationRulePackFixtures.unknownPaths {
            XCTAssertNil(
                try analyze(path: path, registry: registry),
                path
            )
        }
    }

    func testExplanationsDescribeImpactWithoutInventingState() throws {
        let registry = try loader.loadBundledRegistry()
        let paths = [
            "~/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw",
            "~/.colima/_lima/colima/ha.stderr.log",
            "~/Library/Group Containers/HUAQ24HBR6.dev.orbstack/data/data.img",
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
        let path =
            "~/Library/Containers/com.docker.docker/Data/log/vm/init.log"

        let first = try XCTUnwrap(
            analyze(path: path, registry: registry)
        )
        let second = try XCTUnwrap(
            analyze(path: path, registry: registry)
        )

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.matchedRule.id, "docker-desktop-logs")
    }

    func testStorageEngineRecognizesAbsoluteDockerDesktopPath() throws {
        let path =
            "/Users/example/Library/Containers/com.docker.docker/Data/log/vm/init.log"
        let generatedAt = Date(timeIntervalSince1970: 2_100_400_100)
        let scanResult = ScanResult(
            id: UUID(uuidString: "00000000-0000-0000-0000-00000000f601")!,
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
            scanner: ContainersVirtualizationRulePackScanner(
                result: scanResult
            ),
            resultIdentifier: {
                UUID(uuidString: "00000000-0000-0000-0000-00000000f602")!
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

        XCTAssertEqual(intelligence.matchedRule.id, "docker-desktop-logs")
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
                uuidString: "00000000-0000-0000-0000-00000000f603"
            )!,
            scanResultID: UUID(
                uuidString: "00000000-0000-0000-0000-00000000f604"
            )!,
            generatedAt: Date(timeIntervalSince1970: 2_100_400_000)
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

private actor ContainersVirtualizationRulePackScanner: FileSystemScannerProtocol {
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
