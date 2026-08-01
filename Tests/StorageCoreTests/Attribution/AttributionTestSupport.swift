import Foundation

@testable import StorageCore

enum AttributionFixtures {
    static let rootPath = "/attribution"
    static let scanID = UUID(uuidString: "00000000-0000-0000-0000-00000000b801")!
    static let intelligenceID = UUID(uuidString: "00000000-0000-0000-0000-00000000b802")!
    static let generatedAt = Date(timeIntervalSince1970: 2_100_100_000)

    static func mixedAnalysis() throws -> StorageAnalysis {
        try analysis(root: mixedRoot(), rules: mixedRules())
    }

    private static func mixedRoot() -> ScanNode {
        folder(
            path: rootPath,
            size: 1_050,
            children: [
                folder(
                    path: "\(rootPath)/chrome",
                    size: 450,
                    children: [
                        folder(
                            path: "\(rootPath)/chrome/cache",
                            size: 150,
                            children: [
                                file(path: "\(rootPath)/chrome/cache/a.bin", size: 100),
                                file(path: "\(rootPath)/chrome/cache/b.bin", size: 50),
                            ]
                        ),
                        file(path: "\(rootPath)/chrome/profile.db", size: 200),
                        file(path: "\(rootPath)/chrome/unclassified.bin", size: 100),
                    ]
                ),
                folder(
                    path: "\(rootPath)/xcode",
                    size: 300,
                    children: [
                        file(path: "\(rootPath)/xcode/archive.xcarchive", size: 300)
                    ]
                ),
                file(path: "\(rootPath)/unknown.bin", size: 300),
            ]
        )
    }

    private static func mixedRules() -> [Rule] {
        [
            rule(
                id: "chrome-profile",
                application: "Google Chrome",
                profile: RuleProfile(
                    category: .applicationData,
                    risk: .critical,
                    safeToDelete: false
                ),
                patterns: [
                    "\(rootPath)/chrome",
                    "\(rootPath)/chrome/profile.db",
                ]
            ),
            rule(
                id: "chrome-cache",
                application: "Google Chrome",
                profile: RuleProfile(category: .cache, risk: .safe, safeToDelete: true),
                patterns: ["\(rootPath)/chrome/cache/"]
            ),
            rule(
                id: "xcode-archives",
                application: "Xcode",
                profile: RuleProfile(
                    category: .developerTool,
                    risk: .review,
                    safeToDelete: false
                ),
                patterns: ["\(rootPath)/xcode/archive.xcarchive"]
            ),
        ]
    }

    static func emptyAnalysis() -> StorageAnalysis {
        let root = folder(path: rootPath, size: 0)
        return StorageAnalysis(
            scanResult: scanResult(root: root),
            intelligenceResult: IntelligenceResult(
                id: intelligenceID,
                scanResultID: scanID,
                generatedAt: generatedAt,
                explanations: [],
                recommendations: [],
                unexplainedPaths: [root.path]
            )
        )
    }

    static func tiedAnalysis() throws -> StorageAnalysis {
        let root = folder(
            path: rootPath,
            size: 20,
            children: [
                file(path: "\(rootPath)/beta.bin", size: 10),
                file(path: "\(rootPath)/alpha.bin", size: 10),
            ]
        )
        return try analysis(
            root: root,
            rules: [
                rule(
                    id: "beta",
                    application: "Beta",
                    profile: RuleProfile(category: .cache, risk: .safe, safeToDelete: true),
                    patterns: ["\(rootPath)/beta.bin"]
                ),
                rule(
                    id: "alpha",
                    application: "Alpha",
                    profile: RuleProfile(category: .cache, risk: .safe, safeToDelete: true),
                    patterns: ["\(rootPath)/alpha.bin"]
                ),
            ]
        )
    }

    static func tiedCategoryAnalysis() throws -> StorageAnalysis {
        let root = folder(
            path: rootPath,
            size: 20,
            children: [
                file(path: "\(rootPath)/logs.bin", size: 10),
                file(path: "\(rootPath)/cache.bin", size: 10),
            ]
        )
        return try analysis(
            root: root,
            rules: [
                rule(
                    id: "logs",
                    application: "Application",
                    profile: RuleProfile(category: .logs, risk: .safe, safeToDelete: true),
                    patterns: ["\(rootPath)/logs.bin"]
                ),
                rule(
                    id: "cache",
                    application: "Application",
                    profile: RuleProfile(category: .cache, risk: .safe, safeToDelete: true),
                    patterns: ["\(rootPath)/cache.bin"]
                ),
            ]
        )
    }

    static func largeAnalysis(fileCount: Int) throws -> StorageAnalysis {
        let files = (0..<fileCount).map { index in
            file(path: "\(rootPath)/cache/file-\(index)", size: 1)
        }
        let cache = folder(
            path: "\(rootPath)/cache",
            size: UInt64(fileCount),
            children: files
        )
        let root = folder(
            path: rootPath,
            size: UInt64(fileCount),
            children: [cache]
        )
        return try analysis(
            root: root,
            rules: [
                rule(
                    id: "large-cache",
                    application: "Large Application",
                    profile: RuleProfile(category: .cache, risk: .safe, safeToDelete: true),
                    patterns: ["\(rootPath)/cache/"]
                )
            ]
        )
    }
}

private extension AttributionFixtures {
    static func analysis(root: ScanNode, rules: [Rule]) throws -> StorageAnalysis {
        let tree = Tree(root: root)
        let compiled = try RuleCompiler().compile(rules)
        let matches = RuleResolver().resolve(tree: tree, rules: compiled)
        let resolutions = try RuleConflictResolver().resolve(
            matches: matches,
            rules: compiled
        )
        let intelligence = try IntelligenceEngine(
            resultID: intelligenceID,
            scanResultID: scanID,
            generatedAt: generatedAt
        ).analyze(tree: tree, resolutions: resolutions)
        return StorageAnalysis(
            scanResult: scanResult(root: root),
            intelligenceResult: intelligence
        )
    }

    static func scanResult(root: ScanNode) -> ScanResult {
        let counts = nodeCounts(root)
        return ScanResult(
            id: scanID,
            root: root,
            summary: StorageSummary(
                totalCapacityInBytes: 10_000,
                usedCapacityInBytes: 5_000,
                freeCapacityInBytes: 5_000,
                scannedSizeInBytes: logicalBytes(of: root),
                fileCount: counts.files,
                folderCount: counts.folders
            ),
            startedAt: generatedAt.addingTimeInterval(-1),
            completedAt: generatedAt,
            durationInSeconds: 1
        )
    }

    static func rule(
        id: String,
        application: String,
        profile: RuleProfile,
        patterns: [String]
    ) -> Rule {
        Rule(
            id: id,
            schemaVersion: .version2,
            application: application,
            owner: application,
            category: profile.category,
            purpose: "Attribution fixture.",
            explanation: "Attribution fixture rule.",
            riskLevel: profile.risk,
            cleanupStrategy: "Follow the existing recommendation.",
            confidence: 0.95,
            safeToDelete: profile.safeToDelete,
            pathPatterns: patterns,
            references: nil,
            displayName: "\(application) \(id)",
            version: "1.0.0",
            author: "Owly Tests",
            supportedMacOSVersions: .all,
            description: "Attribution fixture rule.",
            priority: 100
        )
    }

    static func file(path: String, size: UInt64) -> ScanNode {
        ScanNode(
            path: path,
            name: URL(fileURLWithPath: path).lastPathComponent,
            content: .file(FileMetadata(sizeInBytes: size))
        )
    }

    static func folder(
        path: String,
        size: UInt64,
        children: [ScanNode] = []
    ) -> ScanNode {
        let counts = children.reduce(into: (files: UInt64(0), folders: UInt64(0))) {
            let childCounts = nodeCounts($1)
            $0.files += childCounts.files
            $0.folders += childCounts.folders
        }
        return ScanNode(
            path: path,
            name: URL(fileURLWithPath: path).lastPathComponent,
            content: .folder(
                FolderMetadata(
                    sizeInBytes: size,
                    fileCount: counts.files,
                    folderCount: counts.folders
                )
            ),
            children: children
        )
    }

    static func logicalBytes(of node: ScanNode) -> UInt64 {
        switch node.content {
        case .file(let metadata):
            metadata.sizeInBytes
        case .folder(let metadata):
            metadata.sizeInBytes
        }
    }

    static func nodeCounts(_ root: ScanNode) -> (files: UInt64, folders: UInt64) {
        var result = (files: UInt64(0), folders: UInt64(0))
        var pending = [root]
        while let node = pending.popLast() {
            pending.append(contentsOf: node.children)
            switch node.content {
            case .file:
                result.files += 1
            case .folder:
                result.folders += 1
            }
        }
        return result
    }

    struct RuleProfile {
        let category: RuleCategory
        let risk: RiskLevel
        let safeToDelete: Bool
    }
}
