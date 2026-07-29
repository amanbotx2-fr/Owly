import Foundation

@testable import StorageCLI
@testable import StorageCore

enum CleanCommandFixtures {
    static let rootPath = "/workspace"
    static let generatedAt = Date(timeIntervalSince1970: 1_930_000_000)
    static let scanID = UUID(uuidString: "00000000-0000-0000-0000-0000000000c1")!
    static let intelligenceID = UUID(uuidString: "00000000-0000-0000-0000-0000000000c2")!

    static let alphaPath = "\(rootPath)/alpha-cache"
    static let cachePath = "\(rootPath)/cache"
    static let cacheChildPath = "\(cachePath)/entry.bin"
    static let criticalPath = "\(rootPath)/critical"
    static let manualPath = "\(rootPath)/manual"
    static let reviewPath = "\(rootPath)/review"
    static let systemPath = "\(rootPath)/system"
    static let unknownPath = "\(rootPath)/unknown"
    static let zetaPath = "\(rootPath)/zeta-cache"

    static var eligiblePaths: [String] {
        [alphaPath, cachePath, zetaPath]
    }

    static func scanResult(
        includeAlpha: Bool = true,
        includeCache: Bool = true,
        includeZeta: Bool = true
    ) -> ScanResult {
        let children = makeChildren(
            includeAlpha: includeAlpha,
            includeCache: includeCache,
            includeZeta: includeZeta
        )
        let scannedBytes = children.reduce(UInt64(0)) {
            $0 + logicalSize(of: $1)
        }
        let root = folder(
            path: rootPath,
            size: scannedBytes,
            folderCount: UInt64(children.count),
            children: children
        )

        return ScanResult(
            id: scanID,
            root: root,
            summary: StorageSummary(
                totalCapacityInBytes: 10_000,
                usedCapacityInBytes: 5_000,
                freeCapacityInBytes: 5_000,
                scannedSizeInBytes: scannedBytes,
                fileCount: includeCache ? 1 : 0,
                folderCount: UInt64(children.count + 1)
            ),
            startedAt: generatedAt.addingTimeInterval(-0.5),
            completedAt: generatedAt,
            durationInSeconds: 0.5
        )
    }

    static func emptyScanResult() -> ScanResult {
        let root = folder(path: rootPath, size: 0)
        return ScanResult(
            id: scanID,
            root: root,
            summary: StorageSummary(
                totalCapacityInBytes: 10_000,
                usedCapacityInBytes: 5_000,
                freeCapacityInBytes: 5_000,
                scannedSizeInBytes: 0,
                fileCount: 0,
                folderCount: 1
            ),
            startedAt: generatedAt,
            completedAt: generatedAt,
            durationInSeconds: 0
        )
    }

    static func rules() -> [Rule] {
        [
            safeRule(
                id: "safe-cache-tree",
                application: "Build Tool",
                owner: "Owly Tests",
                pathPatterns: [cachePath, "\(cachePath)/"]
            ),
            safeRule(
                id: "alpha-cache",
                application: "Alpha",
                owner: "Owly Tests",
                pathPatterns: [alphaPath]
            ),
            safeRule(
                id: "zeta-cache",
                application: "Zeta",
                owner: "Owly Tests",
                pathPatterns: [zetaPath]
            ),
            rule(
                id: "review",
                path: reviewPath,
                category: .cache,
                risk: .review,
                safeToDelete: true
            ),
            rule(
                id: "critical",
                path: criticalPath,
                category: .cache,
                risk: .critical,
                safeToDelete: true
            ),
            rule(
                id: "system",
                path: systemPath,
                category: .system,
                risk: .safe,
                safeToDelete: true
            ),
            rule(
                id: "manual",
                path: manualPath,
                category: .cache,
                risk: .safe,
                safeToDelete: false
            ),
        ]
    }

    static func analysis(
        scanResult: ScanResult = scanResult(),
        rules: [Rule] = rules()
    ) throws -> StorageAnalysis {
        let scanner = SequentialCleanScannerStub(
            outcomes: [.success(scanResult)]
        )
        return try waitForCLIResult {
            try await makeCleanEngine(
                scanner: scanner,
                rules: rules
            ).analyze(
                path: URL(
                    fileURLWithPath: rootPath,
                    isDirectory: true
                )
            )
        }
    }

    private static func makeChildren(
        includeAlpha: Bool,
        includeCache: Bool,
        includeZeta: Bool
    ) -> [ScanNode] {
        var children: [ScanNode] = []
        if includeZeta {
            children.append(folder(path: zetaPath, size: 300))
        }
        children.append(folder(path: reviewPath, size: 400))
        if includeCache {
            children.append(
                folder(
                    path: cachePath,
                    size: 500,
                    fileCount: 1,
                    children: [file(path: cacheChildPath, size: 200)]
                )
            )
        }
        children.append(folder(path: criticalPath, size: 600))
        children.append(folder(path: systemPath, size: 700))
        children.append(folder(path: manualPath, size: 800))
        children.append(folder(path: unknownPath, size: 900))
        if includeAlpha {
            children.append(folder(path: alphaPath, size: 100))
        }
        return children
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

    private static func logicalSize(of node: ScanNode) -> UInt64 {
        switch node.content {
        case .file(let metadata):
            metadata.sizeInBytes
        case .folder(let metadata):
            metadata.sizeInBytes
        }
    }

    private static func safeRule(
        id: String,
        application: String,
        owner: String,
        pathPatterns: [String]
    ) -> Rule {
        Rule(
            id: id,
            schemaVersion: .version1,
            application: application,
            owner: owner,
            category: .cache,
            purpose: "Stores reproducible test cache data.",
            explanation: "\(application) generated this reproducible cache.",
            riskLevel: .safe,
            cleanupStrategy: "Remove the cache when the application is idle.",
            confidence: 1,
            safeToDelete: true,
            pathPatterns: pathPatterns
        )
    }

    private static func rule(
        id: String,
        path: String,
        category: RuleCategory,
        risk: RiskLevel,
        safeToDelete: Bool
    ) -> Rule {
        Rule(
            id: id,
            schemaVersion: .version1,
            application: id.capitalized,
            owner: "Owly Tests",
            category: category,
            purpose: "Supports cleanup safety tests.",
            explanation: "This path exercises the \(id) cleanup policy.",
            riskLevel: risk,
            cleanupStrategy: "Follow the declared cleanup policy.",
            confidence: 1,
            safeToDelete: safeToDelete,
            pathPatterns: [path]
        )
    }
}

actor SequentialCleanScannerStub: FileSystemScannerProtocol {
    enum Outcome: Sendable {
        case success(ScanResult)
        case failure(ScannerError)
    }

    private var outcomes: [Outcome]
    private var scannedURLs: [URL] = []

    init(outcomes: [Outcome]) {
        self.outcomes = outcomes
    }

    func scan(
        at rootURL: URL,
        configuration _: ScannerConfiguration,
        cancellation _: ScannerCancellation,
        progress _: ScannerProgressHandler?
    ) async throws -> ScanResult {
        scannedURLs.append(rootURL)
        guard !outcomes.isEmpty else {
            throw ScannerError.itemNotFound(path: rootURL.path)
        }

        switch outcomes.removeFirst() {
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

actor CleanupFileSystemStub: CleanupFileSystem {
    enum StubError: Error {
        case removalFailed
    }

    private var existingPaths: Set<String>
    private let failingPaths: Set<String>
    private var checkedPaths: [String] = []
    private var removedPaths: [String] = []

    init(
        existingPaths: Set<String>,
        failingPaths: Set<String> = []
    ) {
        self.existingPaths = existingPaths
        self.failingPaths = failingPaths
    }

    func itemExists(atPath path: String) async -> Bool {
        checkedPaths.append(path)
        return existingPaths.contains(path)
    }

    func removeItem(atPath path: String) async throws {
        guard !failingPaths.contains(path) else {
            throw StubError.removalFailed
        }
        guard existingPaths.remove(path) != nil else {
            throw StubError.removalFailed
        }
        removedPaths.append(path)
    }

    func existenceChecks() -> [String] {
        checkedPaths
    }

    func removals() -> [String] {
        removedPaths
    }
}

func makeCleanEngine(
    scanner: SequentialCleanScannerStub,
    rules: [Rule] = CleanCommandFixtures.rules()
) -> StorageEngine {
    StorageEngine(
        configuration: StorageEngineConfiguration(
            ruleSource: .provided(rules)
        ),
        scanner: scanner,
        resultIdentifier: { CleanCommandFixtures.intelligenceID },
        currentDate: { CleanCommandFixtures.generatedAt }
    )
}

func makeCleanCLI(
    scanner: SequentialCleanScannerStub,
    fileSystem: CleanupFileSystemStub,
    rules: [Rule] = CleanCommandFixtures.rules()
) -> OwlyCLI {
    let rootURL = URL(
        fileURLWithPath: CleanCommandFixtures.rootPath,
        isDirectory: true
    )
    return OwlyCLI(
        context: CLIContext(
            configuration: CLIConfiguration(),
            engine: makeCleanEngine(scanner: scanner, rules: rules),
            currentDirectory: rootURL,
            cleanupFileSystem: fileSystem
        )
    )
}
