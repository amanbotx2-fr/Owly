import Foundation
import XCTest

@testable import StorageCore

final class BrowserRulePackIntegrationTests: XCTestCase {
    private let loader = RuleLoader()

    func testRepresentativePathsResolveForEverySupportedBrowser() throws {
        let registry = try loader.loadBundledRegistry()

        for fixture in Self.classificationFixtures {
            let analysis = try analyze(
                path: fixture.path,
                registry: registry
            )

            XCTAssertEqual(analysis.matchedRule.id, fixture.ruleID, fixture.path)
            XCTAssertEqual(
                analysis.recommendations.first?.kind,
                fixture.recommendation,
                fixture.path
            )
            XCTAssertFalse(analysis.explanation.summary.isEmpty, fixture.path)
            XCTAssertFalse(analysis.explanation.purpose.isEmpty, fixture.path)
        }
    }

    func testCookiesProfilesAndDownloadsAreNeverSafeToClean() throws {
        let registry = try loader.loadBundledRegistry()
        let paths = [
            "~/Library/Application Support/Google/Chrome/Default/Cookies",
            "~/Library/Application Support/Google/Chrome/Profile 7/Bookmarks",
            "~/Library/Application Support/Firefox/Profiles/random.default/cookies.sqlite",
            "~/Library/Safari/Bookmarks.plist",
            "~/Downloads/important-project.zip",
        ]

        for path in paths {
            let analysis = try analyze(path: path, registry: registry)

            XCTAssertFalse(analysis.safeToDelete, path)
            XCTAssertNotEqual(
                analysis.recommendations.first?.kind,
                .safeToClean,
                path
            )
        }
    }

    func testHomeRelativeAliasKeepsAbsoluteScannerIdentity() throws {
        let registry = try loader.loadBundledRegistry()
        let absolutePath =
            "/Users/example/Library/Caches/Google/Chrome/Default/Cache/data_0"
        let tree = Tree(root: makeFile(path: absolutePath))
        let matches = RuleResolver().resolve(
            tree: tree,
            rules: registry.compiledRules,
            additionalCandidatePath: { path in
                path.replacingOccurrences(
                    of: "/Users/example/",
                    with: "~/",
                    options: [.anchored]
                )
            }
        )
        let resolutions = try RuleConflictResolver().resolve(
            matches: matches,
            rules: registry.compiledRules
        )

        XCTAssertEqual(resolutions.count, 1)
        XCTAssertEqual(resolutions[0].nodeIdentifier, absolutePath)
        XCTAssertEqual(resolutions[0].matchedPath, absolutePath)
        XCTAssertEqual(resolutions[0].resolvedRuleIdentifier, "chrome-cache")
        XCTAssertEqual(
            resolutions[0].originatingPattern.original,
            "~/Library/Caches/Google/Chrome/"
        )
    }

    func testStorageEngineRecognizesBundledRuleForAbsoluteHomePath() throws {
        let path =
            "/Users/example/Library/Caches/Google/Chrome/Default/Cache/data_0"
        let scanID = UUID(uuidString: "00000000-0000-0000-0000-00000000b003")!
        let resultID = UUID(uuidString: "00000000-0000-0000-0000-00000000b004")!
        let generatedAt = Date(timeIntervalSince1970: 2_100_000_100)
        let scanResult = ScanResult(
            id: scanID,
            root: makeFile(path: path),
            summary: StorageSummary(
                totalCapacityInBytes: 10_000,
                usedCapacityInBytes: 4_000,
                freeCapacityInBytes: 6_000,
                scannedSizeInBytes: 1_024,
                fileCount: 1,
                folderCount: 0
            ),
            startedAt: generatedAt.addingTimeInterval(-0.1),
            completedAt: generatedAt,
            durationInSeconds: 0.1
        )
        let engine = StorageEngine(
            configuration: StorageEngineConfiguration(ruleSource: .bundled),
            scanner: BrowserRulePackScanner(result: scanResult),
            resultIdentifier: { resultID },
            currentDate: { generatedAt },
            homeDirectory: URL(fileURLWithPath: "/Users/example", isDirectory: true)
        )

        let analysis = try waitForAsyncResult {
            try await engine.analyze(
                path: URL(fileURLWithPath: "/Users/example", isDirectory: true)
            )
        }

        XCTAssertEqual(analysis.intelligenceResult.analyses.count, 1)
        XCTAssertEqual(
            analysis.intelligenceResult.analyses[0].matchedRule.id,
            "chrome-cache"
        )
        XCTAssertEqual(
            analysis.intelligenceResult.analyses[0].matchedPath,
            path
        )
        XCTAssertEqual(
            analysis.intelligenceResult.analyses[0].recommendations.first?.kind,
            .safeToClean
        )
    }

    private func analyze(
        path: String,
        registry: RuleRegistry
    ) throws -> IntelligenceAnalysis {
        let tree = Tree(root: makeFile(path: path))
        let matches = RuleResolver().resolve(
            tree: tree,
            rules: registry.compiledRules
        )
        let resolutions = try RuleConflictResolver().resolve(
            matches: matches,
            rules: registry.compiledRules
        )
        let result = try IntelligenceEngine(
            resultID: UUID(uuidString: "00000000-0000-0000-0000-00000000b001")!,
            scanResultID: UUID(uuidString: "00000000-0000-0000-0000-00000000b002")!,
            generatedAt: Date(timeIntervalSince1970: 2_100_000_000)
        ).analyze(
            tree: tree,
            resolutions: resolutions
        )

        return try XCTUnwrap(result.analyses.first, path)
    }

    private func makeFile(path: String) -> ScanNode {
        ScanNode(
            path: path,
            name: String(path.split(separator: "/").last ?? ""),
            content: .file(FileMetadata(sizeInBytes: 1_024))
        )
    }
}

private extension BrowserRulePackIntegrationTests {
    struct ClassificationFixture {
        let path: String
        let ruleID: String
        let recommendation: IntelligenceRecommendation.Kind
    }

    static let classificationFixtures = [
        ClassificationFixture(
            path: "~/Library/Caches/Google/Chrome/Default/Cache/data_0",
            ruleID: "chrome-cache",
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path: "~/Library/Application Support/Chromium/Default/GPUCache/data_0",
            ruleID: "chromium-gpu-cache",
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path: "~/Library/Application Support/Microsoft Edge/Crashpad/pending/report.dmp",
            ruleID: "edge-crash-reports",
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path:
                "~/Library/Application Support/BraveSoftware/Brave-Browser/Default/Sessions/Session_1",
            ruleID: "brave-session-storage",
            recommendation: .review
        ),
        ClassificationFixture(
            path: "~/Library/Caches/Firefox/Profiles/example.default/cache2/entries/item",
            ruleID: "firefox-cache",
            recommendation: .safeToClean
        ),
        ClassificationFixture(
            path:
                "~/Library/Containers/com.apple.Safari/Data/Library/Cookies/Cookies.binarycookies",
            ruleID: "safari-authentication-data",
            recommendation: .keep
        ),
        ClassificationFixture(
            path: "~/Library/Application Support/Arc/StorableSidebar.json",
            ruleID: "arc-profile-data",
            recommendation: .keep
        ),
    ]
}

private actor BrowserRulePackScanner: FileSystemScannerProtocol {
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
