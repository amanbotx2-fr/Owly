import Foundation

@testable import StorageCore

enum AnalyticsFixtures {
    fileprivate static let rootPath = "/analytics"
    fileprivate static let scanID = UUID(
        uuidString: "00000000-0000-0000-0000-00000000a801"
    )!
    fileprivate static let intelligenceID = UUID(
        uuidString: "00000000-0000-0000-0000-00000000a802"
    )!
    fileprivate static let generatedAt = Date(timeIntervalSince1970: 2_100_000_000)
}

extension AnalyticsFixtures {
    static func mixedAnalysis() throws -> StorageAnalysis {
        let root = mixedRoot()
        let rules = [
            rule(
                id: "chrome-cache",
                application: "Google Chrome",
                pattern: "\(rootPath)/chrome/cache/",
                profile: RuleProfile(
                    category: .cache,
                    risk: .safe,
                    safeToDelete: true
                )
            ),
            rule(
                id: "chrome-profile",
                application: "Google Chrome",
                pattern: "\(rootPath)/chrome/profile.db",
                profile: RuleProfile(
                    category: .applicationData,
                    risk: .critical,
                    safeToDelete: false
                )
            ),
            rule(
                id: "xcode-archives",
                application: "Xcode",
                pattern: "\(rootPath)/xcode/archive.xcarchive",
                profile: RuleProfile(
                    category: .developerTool,
                    risk: .review,
                    safeToDelete: false
                )
            ),
        ]
        return try analysis(root: root, rules: rules)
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
        let safeProfile = RuleProfile(
            category: .cache,
            risk: .safe,
            safeToDelete: true
        )
        return try analysis(
            root: root,
            rules: [
                rule(
                    id: "beta-rule",
                    application: "Beta",
                    pattern: "\(rootPath)/beta.bin",
                    profile: safeProfile
                ),
                rule(
                    id: "alpha-rule",
                    application: "Alpha",
                    pattern: "\(rootPath)/alpha.bin",
                    profile: safeProfile
                ),
            ]
        )
    }

    static func manyApplicationsAnalysis() throws -> StorageAnalysis {
        let files = (1...12).map { index in
            file(
                path: "\(rootPath)/app-\(index).bin",
                size: UInt64(index)
            )
        }
        let root = folder(
            path: rootPath,
            size: files.reduce(into: UInt64(0)) {
                $0 += logicalBytes(of: $1)
            },
            children: files
        )
        let safeProfile = RuleProfile(
            category: .cache,
            risk: .safe,
            safeToDelete: true
        )
        let rules = (1...12).map { index in
            rule(
                id: "app-\(index)-rule",
                application: "Application \(index)",
                pattern: "\(rootPath)/app-\(index).bin",
                profile: safeProfile
            )
        }
        return try analysis(root: root, rules: rules)
    }

    static func emptyAnalysis() -> StorageAnalysis {
        unknownAnalysis(fileCount: 0)
    }

    static func unknownAnalysis(fileCount: Int) -> StorageAnalysis {
        let files = (0..<fileCount).map { index in
            file(path: "\(rootPath)/unknown-\(index).bin", size: 1)
        }
        let root = folder(
            path: rootPath,
            size: UInt64(fileCount),
            children: files
        )
        let scanResult = scanResult(root: root)
        return StorageAnalysis(
            scanResult: scanResult,
            intelligenceResult: IntelligenceResult(
                id: intelligenceID,
                scanResultID: scanID,
                generatedAt: generatedAt,
                explanations: [],
                recommendations: [],
                unexplainedPaths: nodePaths(root)
            )
        )
    }
}

private extension AnalyticsFixtures {
    static func mixedRoot() -> ScanNode {
        let cache = folder(
            path: "\(rootPath)/chrome/cache",
            size: 150,
            children: [
                file(path: "\(rootPath)/chrome/cache/a.bin", size: 100),
                file(path: "\(rootPath)/chrome/cache/b.bin", size: 50),
            ]
        )
        let chrome = folder(
            path: "\(rootPath)/chrome",
            size: 350,
            children: [
                cache,
                file(path: "\(rootPath)/chrome/profile.db", size: 200),
            ]
        )
        let xcode = folder(
            path: "\(rootPath)/xcode",
            size: 300,
            children: [
                file(path: "\(rootPath)/xcode/archive.xcarchive", size: 300)
            ]
        )
        return folder(
            path: rootPath,
            size: 1_050,
            children: [
                chrome,
                xcode,
                file(path: "\(rootPath)/unknown.bin", size: 400),
            ]
        )
    }

    static func analysis(
        root: ScanNode,
        rules: [Rule]
    ) throws -> StorageAnalysis {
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
            resultID: intelligenceID,
            scanResultID: scanID,
            generatedAt: generatedAt
        ).analyze(
            tree: tree,
            resolutions: resolutions
        )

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
        pattern: String,
        profile: RuleProfile
    ) -> Rule {
        Rule(
            id: id,
            schemaVersion: .version1,
            application: application,
            owner: "Owly Analytics Tests",
            category: profile.category,
            purpose: "Exercises deterministic analytics.",
            explanation: "This rule supplies analytics test metadata.",
            riskLevel: profile.risk,
            cleanupStrategy: "Follow the declared recommendation.",
            confidence: 0.95,
            safeToDelete: profile.safeToDelete,
            pathPatterns: [pattern]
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
        var files: UInt64 = 0
        var folders: UInt64 = 0
        var pending = [root]

        while let node = pending.popLast() {
            pending.append(contentsOf: node.children)
            switch node.content {
            case .file:
                files += 1
            case .folder:
                folders += 1
            }
        }
        return (files, folders)
    }

    static func nodePaths(_ root: ScanNode) -> [String] {
        var paths: [String] = []
        var pending = [root]

        while let node = pending.popLast() {
            paths.append(node.path)
            pending.append(contentsOf: node.children.reversed())
        }
        return paths
    }

    struct RuleProfile {
        let category: RuleCategory
        let risk: RiskLevel
        let safeToDelete: Bool
    }
}
