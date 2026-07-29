import Foundation

@testable import StorageCLI
@testable import StorageCore

enum DoctorCommandFixtures {
    static let scanID = UUID(uuidString: "00000000-0000-0000-0000-000000000091")!
    static let intelligenceID = UUID(uuidString: "00000000-0000-0000-0000-000000000092")!
    static let generatedAt = Date(timeIntervalSince1970: 1_900_000_000)

    static func healthyResult(path: String = "/healthy") -> ScanResult {
        result(
            root: folder(path: path, size: 100),
            capacityBytes: 1_000,
            usedBytes: 500
        )
    }

    static func nearlyFullResult(path: String = "/nearly-full") -> ScanResult {
        result(
            root: folder(path: path, size: 100),
            capacityBytes: 1_000,
            usedBytes: 960
        )
    }

    static func emptyResult(path: String = "/empty") -> ScanResult {
        result(
            root: folder(path: path, size: 0),
            capacityBytes: 1_000,
            usedBytes: 500
        )
    }

    static func developerResult(path: String = "/developer") -> ScanResult {
        let cache = file(path: "\(path)/DerivedData", size: 400)
        let review = file(path: "\(path)/workspace", size: 300)
        let unknown = file(path: "\(path)/archive.bin", size: 300)
        let root = folder(
            path: path,
            size: 1_000,
            fileCount: 3,
            children: [cache, review, unknown]
        )

        return result(
            root: root,
            capacityBytes: 1_000,
            usedBytes: 750
        )
    }

    static func criticalResult(path: String = "/critical") -> ScanResult {
        result(
            root: folder(path: path, size: 100),
            capacityBytes: 1_000,
            usedBytes: 500
        )
    }

    static func systemRule(path: String) -> Rule {
        rule(
            id: "system-\(URL(fileURLWithPath: path).lastPathComponent)",
            path: path,
            profile: RuleProfile(
                category: .system,
                riskLevel: .safe,
                confidence: 1,
                safeToDelete: false
            )
        )
    }

    static func developerRules(path: String = "/developer") -> [Rule] {
        [
            rule(
                id: "developer-cache",
                path: "\(path)/DerivedData",
                profile: RuleProfile(
                    category: .buildArtifact,
                    riskLevel: .safe,
                    confidence: 1,
                    safeToDelete: true
                )
            ),
            rule(
                id: "developer-workspace",
                path: "\(path)/workspace",
                profile: RuleProfile(
                    category: .developerTool,
                    riskLevel: .review,
                    confidence: 0.6,
                    safeToDelete: false
                )
            ),
        ]
    }

    static func criticalRule(path: String = "/critical") -> Rule {
        rule(
            id: "critical-content",
            path: path,
            profile: RuleProfile(
                category: .userData,
                riskLevel: .critical,
                confidence: 1,
                safeToDelete: false
            )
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
            application: "Doctor Fixture",
            owner: "Owly Tests",
            category: profile.category,
            purpose: "Supports deterministic Doctor tests.",
            explanation: "This rule supplies test metadata.",
            riskLevel: profile.riskLevel,
            cleanupStrategy: "Review the declared storage before making changes.",
            confidence: profile.confidence,
            safeToDelete: profile.safeToDelete,
            pathPatterns: [path]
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
        children: [ScanNode] = []
    ) -> ScanNode {
        ScanNode(
            path: path,
            name: URL(fileURLWithPath: path).lastPathComponent,
            content: .folder(
                FolderMetadata(
                    sizeInBytes: size,
                    fileCount: fileCount,
                    folderCount: 0
                )
            ),
            children: children
        )
    }

    private static func result(
        root: ScanNode,
        capacityBytes: UInt64,
        usedBytes: UInt64
    ) -> ScanResult {
        let logicalBytes: UInt64
        let fileCount: UInt64
        let folderCount: UInt64

        switch root.content {
        case .file(let metadata):
            logicalBytes = metadata.sizeInBytes
            fileCount = 1
            folderCount = 0
        case .folder(let metadata):
            logicalBytes = metadata.sizeInBytes
            fileCount = metadata.fileCount
            folderCount = metadata.folderCount + 1
        }

        return ScanResult(
            id: scanID,
            root: root,
            summary: StorageSummary(
                totalCapacityInBytes: capacityBytes,
                usedCapacityInBytes: usedBytes,
                freeCapacityInBytes: capacityBytes - usedBytes,
                scannedSizeInBytes: logicalBytes,
                fileCount: fileCount,
                folderCount: folderCount
            ),
            startedAt: generatedAt.addingTimeInterval(-0.75),
            completedAt: generatedAt,
            durationInSeconds: 0.75
        )
    }

    private struct RuleProfile {
        let category: RuleCategory
        let riskLevel: RiskLevel
        let confidence: Double
        let safeToDelete: Bool
    }
}

actor DoctorCommandScannerStub: FileSystemScannerProtocol {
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

final class DoctorTestClock: @unchecked Sendable {
    private let lock = NSLock()
    private let dates: [Date]
    private var index = 0

    init(durations: [TimeInterval]) {
        var commandStart = Date(timeIntervalSince1970: 2_100_000_000)
        var values: [Date] = []

        for duration in durations {
            values.append(commandStart)
            values.append(commandStart.addingTimeInterval(duration))
            commandStart = commandStart.addingTimeInterval(duration + 1)
        }
        dates = values.isEmpty ? [commandStart] : values
    }

    func now() -> Date {
        lock.lock()
        defer { lock.unlock() }

        let value = dates[min(index, dates.count - 1)]
        index += 1
        return value
    }
}

func makeDoctorCLI(
    scanner: DoctorCommandScannerStub,
    rules: [Rule] = [],
    currentDirectory: URL,
    clock: DoctorTestClock = DoctorTestClock(durations: [1.25]),
    progressWriter: any ScanProgressWriter = SilentScanProgressWriter()
) -> OwlyCLI {
    let engine = StorageEngine(
        configuration: StorageEngineConfiguration(
            ruleSource: .provided(rules)
        ),
        scanner: scanner,
        resultIdentifier: { DoctorCommandFixtures.intelligenceID },
        currentDate: { DoctorCommandFixtures.generatedAt }
    )
    let context = CLIContext(
        configuration: CLIConfiguration(),
        engine: engine,
        currentDirectory: currentDirectory,
        currentDate: { clock.now() },
        progressWriter: progressWriter
    )
    return OwlyCLI(context: context)
}
