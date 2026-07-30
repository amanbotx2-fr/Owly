import Foundation
import XCTest

@testable import StorageCore

final class AppleDevelopmentRulePackIntegrationTests: XCTestCase {
    private let loader = RuleLoader()

    func testRepresentativeArtifactsResolveToExpectedRecommendations() throws {
        let registry = try loader.loadBundledRegistry()

        for fixture in Self.classificationFixtures {
            let analysis = try XCTUnwrap(
                analyze(path: fixture.path, registry: registry),
                fixture.path
            )

            XCTAssertEqual(analysis.matchedRule.id, fixture.ruleID, fixture.path)
            XCTAssertEqual(
                analysis.recommendations.first?.kind,
                fixture.recommendation,
                fixture.path
            )
            XCTAssertEqual(analysis.safeToDelete, fixture.safeToDelete, fixture.path)
            XCTAssertFalse(analysis.explanation.summary.isEmpty, fixture.path)
            XCTAssertFalse(analysis.explanation.purpose.isEmpty, fixture.path)
        }
    }

    func testAllAppleSimulatorPlatformsRemainReviewOnly() throws {
        let registry = try loader.loadBundledRegistry()
        let deviceNames = [
            "iOS-iPhone",
            "watchOS-Watch",
            "tvOS-Apple-TV",
            "visionOS-Apple-Vision-Pro",
        ]

        for deviceName in deviceNames {
            let path =
                "~/Library/Developer/CoreSimulator/Devices/\(deviceName)/data/"
            let analysis = try XCTUnwrap(
                analyze(path: path, registry: registry),
                path
            )

            XCTAssertEqual(analysis.matchedRule.id, "apple-simulator-devices")
            XCTAssertEqual(analysis.riskLevel, .review)
            XCTAssertFalse(analysis.safeToDelete)
            XCTAssertEqual(analysis.recommendations.first?.kind, .review)
        }
    }

    func testDeviceSupportForEveryApplePlatformRemainsReviewOnly() throws {
        let registry = try loader.loadBundledRegistry()
        let platformDirectories = [
            "iOS DeviceSupport",
            "watchOS DeviceSupport",
            "tvOS DeviceSupport",
            "visionOS DeviceSupport",
        ]

        for directory in platformDirectories {
            let path = "~/Library/Developer/Xcode/\(directory)/Current/Symbols"
            let analysis = try XCTUnwrap(
                analyze(path: path, registry: registry),
                path
            )

            XCTAssertEqual(analysis.matchedRule.id, "xcode-device-support")
            XCTAssertEqual(analysis.recommendations.first?.kind, .review)
            XCTAssertFalse(analysis.safeToDelete)
        }
    }

    func testSpecificXcodeRulesWinOverProtectedManagedDataFallback() throws {
        let registry = try loader.loadBundledRegistry()
        let path =
            "~/Library/Developer/Xcode/DerivedData/Owly-hash/Build/Product"
        let tree = Tree(root: makeFile(path: path))
        let matches = RuleResolver().resolve(
            tree: tree,
            rules: registry.compiledRules
        )
        let resolutions = try RuleConflictResolver().resolve(
            matches: matches,
            rules: registry.compiledRules
        )
        let resolution = try XCTUnwrap(resolutions.first)

        XCTAssertEqual(matches.count, 2)
        XCTAssertEqual(resolution.resolvedRuleIdentifier, "xcode-derived-data")
        XCTAssertTrue(resolution.safeToDelete)
        XCTAssertEqual(
            Set(resolution.discardedMatches.map(\.ruleIdentifier)),
            ["xcode-managed-data"]
        )
    }

    func testXcodeSettingsAndSigningAssetsAlwaysResolveToKeep() throws {
        let registry = try loader.loadBundledRegistry()
        let paths = [
            "~/Library/Developer/Xcode/UserData/IDEEditorCoordinator.plist",
            "~/Library/Developer/Xcode/UserData/Provisioning Profiles/profile.mobileprovision",
            "~/Library/MobileDevice/Provisioning Profiles/legacy.mobileprovision",
            "~/Library/Keychains/login.keychain-db",
        ]

        for path in paths {
            let analysis = try XCTUnwrap(
                analyze(path: path, registry: registry),
                path
            )

            XCTAssertEqual(analysis.riskLevel, .critical, path)
            XCTAssertFalse(analysis.safeToDelete, path)
            XCTAssertEqual(analysis.recommendations.first?.kind, .keep, path)
        }
    }

    func testArbitraryProjectsAndSourceCodeAreNeverClassifiedAsSafe() throws {
        let registry = try loader.loadBundledRegistry()
        let paths = [
            "~/Developer/Owly/Owly.xcodeproj/project.pbxproj",
            "~/Projects/Example/App.xcworkspace/contents.xcworkspacedata",
            "~/Code/Package/Sources/App/main.swift",
        ]

        for path in paths {
            XCTAssertNil(
                try analyze(path: path, registry: registry),
                path
            )
        }
    }

    func testStorageEngineRecognizesDerivedDataFromAbsoluteHomePath() throws {
        let path =
            "/Users/example/Library/Developer/Xcode/DerivedData/Owly/Build/output.o"
        let generatedAt = Date(timeIntervalSince1970: 2_100_100_100)
        let scanResult = ScanResult(
            id: UUID(uuidString: "00000000-0000-0000-0000-00000000a301")!,
            root: makeFile(path: path),
            summary: StorageSummary(
                totalCapacityInBytes: 10_000,
                usedCapacityInBytes: 4_000,
                freeCapacityInBytes: 6_000,
                scannedSizeInBytes: 2_048,
                fileCount: 1,
                folderCount: 0
            ),
            startedAt: generatedAt.addingTimeInterval(-0.1),
            completedAt: generatedAt,
            durationInSeconds: 0.1
        )
        let engine = StorageEngine(
            configuration: StorageEngineConfiguration(ruleSource: .bundled),
            scanner: AppleDevelopmentRulePackScanner(result: scanResult),
            resultIdentifier: {
                UUID(uuidString: "00000000-0000-0000-0000-00000000a302")!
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

        XCTAssertEqual(intelligence.matchedRule.id, "xcode-derived-data")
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
                uuidString: "00000000-0000-0000-0000-00000000a303"
            )!,
            scanResultID: UUID(
                uuidString: "00000000-0000-0000-0000-00000000a304"
            )!,
            generatedAt: Date(timeIntervalSince1970: 2_100_100_000)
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
            content: .file(FileMetadata(sizeInBytes: 2_048))
        )
    }
}

private extension AppleDevelopmentRulePackIntegrationTests {
    struct ClassificationFixture {
        let path: String
        let ruleID: String
        let recommendation: IntelligenceRecommendation.Kind
        let safeToDelete: Bool
    }

    static let classificationFixtures = [
        ClassificationFixture(
            path: "~/Library/Developer/Xcode/DerivedData/App/Index.noindex/item",
            ruleID: "xcode-derived-data",
            recommendation: .safeToClean,
            safeToDelete: true
        ),
        ClassificationFixture(
            path: "~/Library/Developer/Xcode/Archives/2026/App.xcarchive",
            ruleID: "xcode-archives",
            recommendation: .review,
            safeToDelete: false
        ),
        ClassificationFixture(
            path: "~/Library/Caches/org.swift.swiftpm/repositories/package.git",
            ruleID: "swiftpm-shared-cache",
            recommendation: .safeToClean,
            safeToDelete: true
        ),
        ClassificationFixture(
            path: "~/Library/Developer/CoreSimulator/Caches/dyld/",
            ruleID: "apple-simulator-caches",
            recommendation: .review,
            safeToDelete: false
        ),
        ClassificationFixture(
            path: "~/Library/Logs/CoreSimulator/device.log",
            ruleID: "apple-simulator-logs",
            recommendation: .review,
            safeToDelete: false
        ),
        ClassificationFixture(
            path: "/Library/Developer/CoreSimulator/Volumes/iOS_18/",
            ruleID: "apple-simulator-runtimes",
            recommendation: .review,
            safeToDelete: false
        ),
        ClassificationFixture(
            path: "~/Library/Developer/Packages/HardwareSupport.pkg",
            ruleID: "xcode-device-support",
            recommendation: .review,
            safeToDelete: false
        ),
        ClassificationFixture(
            path: "~/Library/Developer/Xcode/DocumentationIndex/search.db",
            ruleID: "xcode-documentation-cache",
            recommendation: .safeToClean,
            safeToDelete: true
        ),
    ]
}

private actor AppleDevelopmentRulePackScanner: FileSystemScannerProtocol {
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
