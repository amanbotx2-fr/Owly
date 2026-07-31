import Foundation

@testable import StorageCLI
@testable import StorageCore

enum ScanCommandFixtures {
    static let scanID = UUID(uuidString: "00000000-0000-0000-0000-000000000081")!
    static let intelligenceID = UUID(uuidString: "00000000-0000-0000-0000-000000000082")!
    static let generatedAt = Date(timeIntervalSince1970: 1_800_000_000)

    static func populatedResult(path: String = "/fixture") -> ScanResult {
        let cachedFile = ScanNode(
            path: "\(path)/cache/item.bin",
            name: "item.bin",
            content: .file(FileMetadata(sizeInBytes: 100))
        )
        let cache = ScanNode(
            path: "\(path)/cache",
            name: "cache",
            content: .folder(
                FolderMetadata(
                    sizeInBytes: 100,
                    fileCount: 1,
                    folderCount: 0
                )
            ),
            children: [cachedFile]
        )
        let retainedFile = ScanNode(
            path: "\(path)/keep.txt",
            name: "keep.txt",
            content: .file(FileMetadata(sizeInBytes: 50))
        )
        let root = ScanNode(
            path: path,
            name: URL(fileURLWithPath: path).lastPathComponent,
            content: .folder(
                FolderMetadata(
                    sizeInBytes: 150,
                    fileCount: 2,
                    folderCount: 1
                )
            ),
            children: [cache, retainedFile]
        )

        return result(
            root: root,
            logicalBytes: 150,
            fileCount: 2,
            folderCount: 2
        )
    }

    static func emptyResult(path: String = "/empty") -> ScanResult {
        result(
            root: ScanNode(
                path: path,
                name: URL(fileURLWithPath: path).lastPathComponent,
                content: .folder(
                    FolderMetadata(
                        sizeInBytes: 0,
                        fileCount: 0,
                        folderCount: 0
                    )
                )
            ),
            logicalBytes: 0,
            fileCount: 0,
            folderCount: 1
        )
    }

    static func warningResult(path: String = "/fixture") -> ScanResult {
        let result = populatedResult(path: path)
        return ScanResult(
            id: result.id,
            root: result.root,
            summary: result.summary,
            startedAt: result.startedAt,
            completedAt: result.completedAt,
            durationInSeconds: result.durationInSeconds,
            diagnostics: [
                permissionDiagnostic(path: "\(path)/zeta-denied"),
                permissionDiagnostic(path: "\(path)/alpha-denied"),
            ]
        )
    }

    static func permissionDiagnostic(path: String) -> ScannerDiagnostic {
        ScannerDiagnostic(
            path: path,
            api: .contentsOfDirectory,
            reason: "Operation not permitted",
            cocoaErrorCode: 257,
            posixErrorCode: 1
        )
    }

    static func largeResult(path: String = "/large", fileCount: Int = 2_000) -> ScanResult {
        let files = (0..<fileCount).map { index in
            ScanNode(
                path: "\(path)/item-\(index).dat",
                name: "item-\(index).dat",
                content: .file(FileMetadata(sizeInBytes: 1))
            )
        }
        let root = ScanNode(
            path: path,
            name: URL(fileURLWithPath: path).lastPathComponent,
            content: .folder(
                FolderMetadata(
                    sizeInBytes: UInt64(fileCount),
                    fileCount: UInt64(fileCount),
                    folderCount: 0
                )
            ),
            children: files
        )
        return result(
            root: root,
            logicalBytes: UInt64(fileCount),
            fileCount: UInt64(fileCount),
            folderCount: 1
        )
    }

    static func safeRule(path: String = "/fixture/cache") -> Rule {
        Rule(
            id: "fixture-cache",
            schemaVersion: .version1,
            application: "Fixture Tool",
            owner: "Owly Tests",
            category: .cache,
            purpose: "Stores reproducible fixture cache data.",
            explanation: "The fixture tool recreates this cache.",
            riskLevel: .safe,
            cleanupStrategy: "Remove the cache after reviewing it.",
            confidence: 1,
            safeToDelete: true,
            pathPatterns: [path]
        )
    }

    static var progressSnapshots: [ScannerProgress] {
        [
            ScannerProgress(
                currentPath: "/fixture",
                processedFiles: 0,
                processedFolders: 0,
                bytesScanned: 0,
                percentage: 0
            ),
            ScannerProgress(
                currentPath: "/fixture/cache/item.bin",
                processedFiles: 1,
                processedFolders: 0,
                bytesScanned: 100,
                percentage: nil
            ),
            ScannerProgress(
                currentPath: "/fixture",
                processedFiles: 2,
                processedFolders: 2,
                bytesScanned: 150,
                percentage: 100
            ),
        ]
    }

    private static func result(
        root: ScanNode,
        logicalBytes: UInt64,
        fileCount: UInt64,
        folderCount: UInt64
    ) -> ScanResult {
        ScanResult(
            id: scanID,
            root: root,
            summary: StorageSummary(
                totalCapacityInBytes: 1_000,
                usedCapacityInBytes: 750,
                freeCapacityInBytes: 250,
                scannedSizeInBytes: logicalBytes,
                fileCount: fileCount,
                folderCount: folderCount
            ),
            startedAt: generatedAt.addingTimeInterval(-0.75),
            completedAt: generatedAt,
            durationInSeconds: 0.75
        )
    }
}

actor ScanCommandScannerStub: FileSystemScannerProtocol {
    enum Behavior: Sendable {
        case success(ScanResult)
        case failure(ScannerError)
    }

    private let behavior: Behavior
    private let progressSnapshots: [ScannerProgress]
    private var scannedURLs: [URL] = []

    init(
        behavior: Behavior,
        progressSnapshots: [ScannerProgress] = ScanCommandFixtures.progressSnapshots
    ) {
        self.behavior = behavior
        self.progressSnapshots = progressSnapshots
    }

    func scan(
        at rootURL: URL,
        configuration _: ScannerConfiguration,
        cancellation _: ScannerCancellation,
        progress: ScannerProgressHandler?
    ) async throws -> ScanResult {
        scannedURLs.append(rootURL)

        for snapshot in progressSnapshots {
            progress?(snapshot)
        }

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

final class RecordingScanProgressWriter: ScanProgressWriter, @unchecked Sendable {
    private let lock = NSLock()
    private var storedSnapshots: [ScannerProgress] = []
    private var storedFinishCount = 0

    var snapshots: [ScannerProgress] {
        lock.lock()
        defer { lock.unlock() }
        return storedSnapshots
    }

    var finishCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return storedFinishCount
    }

    func update(_ progress: ScannerProgress) {
        lock.lock()
        storedSnapshots.append(progress)
        lock.unlock()
    }

    func finish() {
        lock.lock()
        storedFinishCount += 1
        lock.unlock()
    }
}

final class ScanTestClock: @unchecked Sendable {
    private let lock = NSLock()
    private let dates: [Date]
    private var index = 0

    init(durations: [TimeInterval]) {
        var commandStart = Date(timeIntervalSince1970: 2_000_000_000)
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

func makeScanCLI(
    scanner: ScanCommandScannerStub,
    rules: [Rule] = [],
    currentDirectory: URL = URL(fileURLWithPath: "/fixture", isDirectory: true),
    clock: ScanTestClock = ScanTestClock(durations: [1.25]),
    progressWriter: any ScanProgressWriter = RecordingScanProgressWriter()
) -> OwlyCLI {
    let engine = StorageEngine(
        configuration: StorageEngineConfiguration(
            ruleSource: .provided(rules)
        ),
        scanner: scanner,
        resultIdentifier: { ScanCommandFixtures.intelligenceID },
        currentDate: { ScanCommandFixtures.generatedAt }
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
