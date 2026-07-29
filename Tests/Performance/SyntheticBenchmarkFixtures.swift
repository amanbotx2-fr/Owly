import Foundation

@testable import StorageCore

enum BenchmarkDatasetSizes {
    static let representative = [10, 100, 1_000, 10_000, 100_000]

    static func iterations(for size: Int) -> UInt64 {
        switch size {
        case ..<100:
            25
        case ..<1_000:
            10
        case ..<10_000:
            3
        case ..<100_000:
            2
        default:
            1
        }
    }
}

struct SyntheticBenchmarkDataset: Sendable {
    static let rootPath = "/benchmark"
    static let scanIdentifier = UUID(
        uuidString: "00000000-0000-0000-0000-00000000d001"
    )!
    static let intelligenceIdentifier = UUID(
        uuidString: "00000000-0000-0000-0000-00000000d002"
    )!
    static let generatedAt = Date(timeIntervalSince1970: 2_000_000_000)

    let nodeCount: Int
    let root: ScanNode
    let scanResult: ScanResult
    let rules: [Rule]

    init(nodeCount: Int) {
        self.nodeCount = nodeCount
        root = Self.makeRoot(nodeCount: nodeCount)
        scanResult = Self.makeScanResult(
            root: root,
            nodeCount: nodeCount
        )
        rules = Self.analysisRules()
    }

    func analysis() throws -> StorageAnalysis {
        let tree = Tree(root: root)
        let compiledRules = try RuleCompiler().compile(rules)
        let matches = RuleResolver().resolve(
            tree: tree,
            rules: compiledRules
        )
        let resolutions = try RuleConflictResolver().resolve(
            matches: matches,
            rules: compiledRules
        )
        let intelligence = try IntelligenceEngine(
            resultID: Self.intelligenceIdentifier,
            scanResultID: Self.scanIdentifier,
            generatedAt: Self.generatedAt
        ).analyze(
            tree: tree,
            resolutions: resolutions
        )

        return StorageAnalysis(
            scanResult: scanResult,
            intelligenceResult: intelligence
        )
    }

    static func compilationRules(count: Int) -> [Rule] {
        (0..<count).map { index in
            makeRule(
                id: "compile-\(index)",
                patterns: ["/benchmark/compile-\(index)"]
            )
        }
    }

    static func resolutionRules() -> [Rule] {
        analysisRules()
            + (0..<3).map { index in
                makeRule(
                    id: "nonmatching-\(index)",
                    patterns: ["/outside/nonmatching-\(index)"]
                )
            }
    }

    private static func makeRoot(nodeCount: Int) -> ScanNode {
        precondition(nodeCount >= 2)

        let descendants = nodeCount - 1
        let folderCount = min(
            100,
            max(1, descendants / 1_000)
        )
        let fileCount = descendants - folderCount

        return ScanNode(
            path: rootPath,
            name: "benchmark",
            content: .folder(
                FolderMetadata(
                    sizeInBytes: UInt64(fileCount),
                    fileCount: UInt64(fileCount),
                    folderCount: UInt64(folderCount)
                )
            ),
            children: makeFolders(
                fileCount: fileCount,
                folderCount: folderCount
            )
        )
    }

    private static func makeFolders(
        fileCount: Int,
        folderCount: Int
    ) -> [ScanNode] {
        let baseFilesPerFolder = fileCount / folderCount
        let extraFiles = fileCount % folderCount
        var nextFileIndex = 0
        var folders: [ScanNode] = []
        folders.reserveCapacity(folderCount)

        for folderIndex in 0..<folderCount {
            let count = baseFilesPerFolder + (folderIndex < extraFiles ? 1 : 0)
            let folderName = padded("group", index: folderIndex)
            let folderPath = "\(rootPath)/\(folderName)"
            let files = makeFiles(
                count: count,
                folderPath: folderPath,
                firstIndex: nextFileIndex
            )
            nextFileIndex += count

            folders.append(
                ScanNode(
                    path: folderPath,
                    name: folderName,
                    content: .folder(
                        FolderMetadata(
                            sizeInBytes: UInt64(count),
                            fileCount: UInt64(count),
                            folderCount: 0
                        )
                    ),
                    children: files
                )
            )
        }
        return folders
    }

    private static func makeFiles(
        count: Int,
        folderPath: String,
        firstIndex: Int
    ) -> [ScanNode] {
        (0..<count).map { offset in
            let fileName =
                padded(
                    "node",
                    index: firstIndex + offset
                ) + ".dat"
            return ScanNode(
                path: "\(folderPath)/\(fileName)",
                name: fileName,
                content: .file(
                    FileMetadata(sizeInBytes: 1)
                )
            )
        }
    }

    private static func makeScanResult(
        root: ScanNode,
        nodeCount: Int
    ) -> ScanResult {
        let folderCount = root.children.count + 1
        let fileCount = nodeCount - folderCount

        return ScanResult(
            id: scanIdentifier,
            root: root,
            summary: StorageSummary(
                totalCapacityInBytes: 1_000_000_000,
                usedCapacityInBytes: 500_000_000,
                freeCapacityInBytes: 500_000_000,
                scannedSizeInBytes: UInt64(fileCount),
                fileCount: UInt64(fileCount),
                folderCount: UInt64(folderCount)
            ),
            startedAt: generatedAt.addingTimeInterval(-1),
            completedAt: generatedAt,
            durationInSeconds: 1
        )
    }

    private static func analysisRules() -> [Rule] {
        [
            makeRule(
                id: "benchmark-owned-data",
                patterns: [rootPath, "\(rootPath)/"]
            )
        ]
    }

    private static func makeRule(
        id: String,
        patterns: [String]
    ) -> Rule {
        Rule(
            id: id,
            schemaVersion: .version1,
            application: "Owly Benchmark",
            owner: "Owly",
            category: .cache,
            purpose: "Provides deterministic performance data.",
            explanation: "Owly generated this synthetic benchmark data.",
            riskLevel: .safe,
            cleanupStrategy: "Discard the synthetic benchmark data.",
            confidence: 1,
            safeToDelete: true,
            pathPatterns: patterns
        )
    }

    private static func padded(
        _ prefix: String,
        index: Int
    ) -> String {
        "\(prefix)-\(String(format: "%06d", index))"
    }
}
