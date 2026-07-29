import Foundation

@testable import StorageCLI
@testable import StorageCore

enum SearchCommandFixtures {
    static let scanID = UUID(uuidString: "00000000-0000-0000-0000-0000000000b1")!
    static let intelligenceID = UUID(uuidString: "00000000-0000-0000-0000-0000000000b2")!
    static let generatedAt = Date(timeIntervalSince1970: 1_920_000_000)
    static let rootPath = "/workspace"

    static func scanResult() -> ScanResult {
        let archive = file(
            path: "\(rootPath)/tools/mydockerarchive",
            size: 300
        )
        let tools = folder(
            path: "\(rootPath)/tools",
            size: 300,
            fileCount: 1,
            children: [archive]
        )
        let root = folder(
            path: rootPath,
            size: 1_350,
            fileCount: 2,
            folderCount: 5,
            children: [
                folder(path: "\(rootPath)/Docker", size: 100),
                folder(path: "\(rootPath)/docker-data", size: 400),
                folder(path: "\(rootPath)/Alpha", size: 200),
                folder(path: "\(rootPath)/Zeta", size: 300),
                file(path: "\(rootPath)/DockerNotes", size: 50),
                tools,
            ]
        )

        return ScanResult(
            id: scanID,
            root: root,
            summary: StorageSummary(
                totalCapacityInBytes: 10_000,
                usedCapacityInBytes: 5_000,
                freeCapacityInBytes: 5_000,
                scannedSizeInBytes: 1_350,
                fileCount: 2,
                folderCount: 6
            ),
            startedAt: generatedAt.addingTimeInterval(-0.5),
            completedAt: generatedAt,
            durationInSeconds: 0.5
        )
    }

    static func rules() -> [Rule] {
        [
            dockerApplicationRule(),
            dockerCacheRule(),
            dockerToolRule(),
            xcodeBuildRule(),
        ]
    }

    private static func dockerApplicationRule() -> Rule {
        rule(
            id: "docker-app-data",
            path: "\(rootPath)/Docker",
            profile: RuleProfile(
                application: "Docker Desktop",
                owner: "Docker Inc.",
                category: .applicationData,
                explanation: "Docker stores persistent application data here.",
                riskLevel: .review,
                confidence: 0.85,
                safeToDelete: false
            )
        )
    }

    private static func dockerCacheRule() -> Rule {
        rule(
            id: "docker-cache",
            path: "\(rootPath)/docker-data",
            profile: RuleProfile(
                application: "Docker Desktop",
                owner: "Docker Inc.",
                category: .cache,
                explanation: "Docker generated this reproducible cache data.",
                riskLevel: .safe,
                confidence: 0.95,
                safeToDelete: true
            )
        )
    }

    private static func dockerToolRule() -> Rule {
        rule(
            id: "docker-tool",
            path: "\(rootPath)/Alpha",
            profile: RuleProfile(
                application: "Docker",
                owner: "Docker Inc.",
                category: .developerTool,
                explanation: "This fixture represents protected Docker tooling.",
                riskLevel: .critical,
                confidence: 1,
                safeToDelete: false
            )
        )
    }

    private static func xcodeBuildRule() -> Rule {
        rule(
            id: "xcode-build",
            path: "\(rootPath)/Zeta",
            profile: RuleProfile(
                application: "Xcode",
                owner: "Apple",
                category: .buildArtifact,
                explanation: "Xcode generated these reproducible build artifacts.",
                riskLevel: .safe,
                confidence: 0.9,
                safeToDelete: true
            )
        )
    }

    private static func file(path: String, size: UInt64) -> ScanNode {
        ScanNode(
            path: path,
            name: URL(fileURLWithPath: path).lastPathComponent,
            content: .file(FileMetadata(sizeInBytes: size))
        )
    }

    private static func folder(
        path: String,
        size: UInt64,
        fileCount: UInt64 = 0,
        folderCount: UInt64 = 0,
        children: [ScanNode] = []
    ) -> ScanNode {
        ScanNode(
            path: path,
            name: URL(fileURLWithPath: path).lastPathComponent,
            content: .folder(
                FolderMetadata(
                    sizeInBytes: size,
                    fileCount: fileCount,
                    folderCount: folderCount
                )
            ),
            children: children
        )
    }

    private static func rule(
        id: String,
        path: String,
        profile: RuleProfile
    ) -> Rule {
        Rule(
            id: id,
            schemaVersion: .version1,
            application: profile.application,
            owner: profile.owner,
            category: profile.category,
            purpose: "Supports deterministic Search tests.",
            explanation: profile.explanation,
            riskLevel: profile.riskLevel,
            cleanupStrategy: "Follow the authoritative rule metadata.",
            confidence: profile.confidence,
            safeToDelete: profile.safeToDelete,
            pathPatterns: [path]
        )
    }

    private struct RuleProfile {
        let application: String
        let owner: String
        let category: RuleCategory
        let explanation: String
        let riskLevel: RiskLevel
        let confidence: Double
        let safeToDelete: Bool
    }
}

actor SearchCommandScannerStub: FileSystemScannerProtocol {
    enum Behavior: Sendable {
        case success(ScanResult)
        case failure(ScannerError)
    }

    private let behavior: Behavior
    private var scannedURLs: [URL] = []

    init(behavior: Behavior) {
        self.behavior = behavior
    }

    func scan(
        at rootURL: URL,
        configuration _: ScannerConfiguration,
        cancellation _: ScannerCancellation,
        progress _: ScannerProgressHandler?
    ) async throws -> ScanResult {
        scannedURLs.append(rootURL)

        switch behavior {
        case .success(let result):
            return result
        case .failure(let error):
            throw error
        }
    }

    func receivedURLs() -> [URL] {
        scannedURLs
    }
}

func makeSearchCLI(
    scanner: SearchCommandScannerStub,
    rules: [Rule] = SearchCommandFixtures.rules(),
    currentDirectory: URL = URL(
        fileURLWithPath: SearchCommandFixtures.rootPath,
        isDirectory: true
    )
) -> OwlyCLI {
    let engine = StorageEngine(
        configuration: StorageEngineConfiguration(
            ruleSource: .provided(rules)
        ),
        scanner: scanner,
        resultIdentifier: { SearchCommandFixtures.intelligenceID },
        currentDate: { SearchCommandFixtures.generatedAt }
    )
    let context = CLIContext(
        configuration: CLIConfiguration(),
        engine: engine,
        currentDirectory: currentDirectory,
        progressWriter: SilentScanProgressWriter()
    )
    return OwlyCLI(context: context)
}
