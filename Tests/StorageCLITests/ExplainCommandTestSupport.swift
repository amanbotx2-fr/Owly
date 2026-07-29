import Foundation

@testable import StorageCLI
@testable import StorageCore

enum ExplainCommandFixtures {
    static let scanID = UUID(uuidString: "00000000-0000-0000-0000-0000000000a1")!
    static let intelligenceID = UUID(uuidString: "00000000-0000-0000-0000-0000000000a2")!
    static let generatedAt = Date(timeIntervalSince1970: 1_910_000_000)

    static let applicationPath = "/Users/test/Library/Developer/Xcode/DerivedData"
    static let systemPath = "/System/Library/Caches"
    static let userPath = "/Users/test/Documents"
    static let unknownPath = "/Users/test/Mystery"

    static func applicationResult() -> ScanResult {
        folderResult(path: applicationPath, size: 4_096)
    }

    static func systemResult() -> ScanResult {
        folderResult(path: systemPath, size: 2_048)
    }

    static func userResult() -> ScanResult {
        folderResult(path: userPath, size: 1_024)
    }

    static func unknownResult() -> ScanResult {
        let childPath = "\(unknownPath)/KnownChild"
        let child = folder(path: childPath, size: 512)
        let root = folder(
            path: unknownPath,
            size: 512,
            folderCount: 1,
            children: [child]
        )
        return result(root: root)
    }

    static func applicationRule(path: String = applicationPath) -> Rule {
        rule(
            id: "xcode-derived-data",
            path: path,
            profile: RuleProfile(
                application: "Xcode",
                owner: "Apple",
                category: .buildArtifact,
                purpose: "Stores reproducible Xcode build products.",
                explanation: "Xcode generated this derived build data.",
                riskLevel: .safe,
                cleanupStrategy: "Remove it when Xcode is not building.",
                confidence: 0.95,
                safeToDelete: true
            )
        )
    }

    static func systemRule() -> Rule {
        rule(
            id: "macos-system-cache",
            path: systemPath,
            profile: RuleProfile(
                application: "macOS",
                owner: "Apple",
                category: .system,
                purpose: "Supports operating-system cache management.",
                explanation: "macOS manages this system storage.",
                riskLevel: .critical,
                cleanupStrategy: "Leave this storage under system management.",
                confidence: 1,
                safeToDelete: false
            )
        )
    }

    static func userRule() -> Rule {
        rule(
            id: "user-documents",
            path: userPath,
            profile: RuleProfile(
                application: "User Documents",
                owner: "Current User",
                category: .userData,
                purpose: "Stores user-created documents.",
                explanation: "This directory contains user-owned documents.",
                riskLevel: .critical,
                cleanupStrategy: "Keep these files unless the owner reviews them.",
                confidence: 0.8,
                safeToDelete: false
            )
        )
    }

    static func knownChildRule() -> Rule {
        rule(
            id: "known-child",
            path: "\(unknownPath)/KnownChild",
            profile: RuleProfile(
                application: "Child Application",
                owner: "Child Owner",
                category: .applicationData,
                purpose: "Supports the child fixture.",
                explanation: "Only the child path has deterministic metadata.",
                riskLevel: .review,
                cleanupStrategy: "Review the child path.",
                confidence: 0.8,
                safeToDelete: false
            )
        )
    }

    private static func folderResult(path: String, size: UInt64) -> ScanResult {
        result(root: folder(path: path, size: size))
    }

    private static func folder(
        path: String,
        size: UInt64,
        folderCount: UInt64 = 0,
        children: [ScanNode] = []
    ) -> ScanNode {
        ScanNode(
            path: path,
            name: URL(fileURLWithPath: path).lastPathComponent,
            content: .folder(
                FolderMetadata(
                    sizeInBytes: size,
                    fileCount: 0,
                    folderCount: folderCount
                )
            ),
            children: children
        )
    }

    private static func result(root: ScanNode) -> ScanResult {
        let metadata: FolderMetadata
        switch root.content {
        case .file:
            preconditionFailure("Explain fixtures use folder roots.")
        case .folder(let folderMetadata):
            metadata = folderMetadata
        }

        return ScanResult(
            id: scanID,
            root: root,
            summary: StorageSummary(
                totalCapacityInBytes: 10_000,
                usedCapacityInBytes: 5_000,
                freeCapacityInBytes: 5_000,
                scannedSizeInBytes: metadata.sizeInBytes,
                fileCount: metadata.fileCount,
                folderCount: metadata.folderCount + 1
            ),
            startedAt: generatedAt.addingTimeInterval(-0.25),
            completedAt: generatedAt,
            durationInSeconds: 0.25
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
            purpose: profile.purpose,
            explanation: profile.explanation,
            riskLevel: profile.riskLevel,
            cleanupStrategy: profile.cleanupStrategy,
            confidence: profile.confidence,
            safeToDelete: profile.safeToDelete,
            pathPatterns: [path]
        )
    }

    private struct RuleProfile {
        let application: String
        let owner: String
        let category: RuleCategory
        let purpose: String
        let explanation: String
        let riskLevel: RiskLevel
        let cleanupStrategy: String
        let confidence: Double
        let safeToDelete: Bool
    }
}

actor ExplainCommandScannerStub: FileSystemScannerProtocol {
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

func makeExplainCLI(
    scanner: ExplainCommandScannerStub,
    rules: [Rule] = [],
    currentDirectory: URL
) -> OwlyCLI {
    let engine = StorageEngine(
        configuration: StorageEngineConfiguration(
            ruleSource: .provided(rules)
        ),
        scanner: scanner,
        resultIdentifier: { ExplainCommandFixtures.intelligenceID },
        currentDate: { ExplainCommandFixtures.generatedAt }
    )
    let context = CLIContext(
        configuration: CLIConfiguration(),
        engine: engine,
        currentDirectory: currentDirectory,
        progressWriter: SilentScanProgressWriter()
    )
    return OwlyCLI(context: context)
}
