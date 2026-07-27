import Foundation
import XCTest

@testable import StorageCore

enum ModelFixtures {
    static var timestamp: Date {
        Date(timeIntervalSince1970: 1_700_000_000)
    }

    static func identifier(_ finalByte: UInt8) -> UUID {
        UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, finalByte))
    }

    static func fileMetadata() -> FileMetadata {
        FileMetadata(
            sizeInBytes: 4_096,
            creationDate: timestamp,
            modificationDate: timestamp.addingTimeInterval(60),
            isHidden: false,
            isSymbolicLink: false
        )
    }

    static func folderMetadata() -> FolderMetadata {
        FolderMetadata(
            sizeInBytes: 8_192,
            fileCount: 1,
            folderCount: 0,
            creationDate: timestamp,
            modificationDate: timestamp.addingTimeInterval(120),
            isHidden: false,
            isSymbolicLink: false
        )
    }

    static func rootNode() -> ScanNode {
        let fileNode = ScanNode(
            path: "/Users/example/file.log",
            name: "file.log",
            content: .file(fileMetadata())
        )

        return ScanNode(
            path: "/Users/example",
            name: "example",
            content: .folder(folderMetadata()),
            children: [fileNode]
        )
    }

    static func storageSummary() -> StorageSummary {
        StorageSummary(
            totalCapacityInBytes: 1_000_000,
            usedCapacityInBytes: 700_000,
            freeCapacityInBytes: 300_000,
            scannedSizeInBytes: 8_192,
            fileCount: 1,
            folderCount: 1
        )
    }

    static func scanResult() -> ScanResult {
        ScanResult(
            id: identifier(1),
            root: rootNode(),
            summary: storageSummary(),
            startedAt: timestamp,
            completedAt: timestamp.addingTimeInterval(2.5),
            durationInSeconds: 2.5
        )
    }

    static func recommendation() -> Recommendation {
        Recommendation(
            id: identifier(2),
            title: "Review Derived Data",
            details: "Xcode build artifacts can consume significant storage.",
            path: "~/Library/Developer/Xcode/DerivedData",
            riskLevel: .review,
            removalImpact: "Xcode will rebuild removed artifacts when needed.",
            estimatedRecoverableBytes: 4_096
        )
    }

    static func explanation() -> Explanation {
        Explanation(
            path: "~/Library/Developer/Xcode/DerivedData",
            owner: "Xcode",
            purpose: "Stores intermediate build products.",
            riskLevel: .safe,
            removalImpact: "The next Xcode build may take longer.",
            confidence: 0.98
        )
    }

    static func rule() -> Rule {
        Rule(
            id: "xcode-derived-data",
            name: "Xcode Derived Data",
            pathPatterns: ["~/Library/Developer/Xcode/DerivedData/**"],
            owner: "Xcode",
            purpose: "Stores intermediate build products.",
            explanation: "Derived Data is recreated by Xcode as projects are built.",
            riskLevel: .safe,
            cleanupStrategy: "Remove selected Derived Data directories.",
            estimatedRecoverableBytes: 4_096
        )
    }

    static func cleanupPlan() -> CleanupPlan {
        let item = CleanupPlan.Item(
            id: identifier(3),
            path: "~/Library/Developer/Xcode/DerivedData",
            reason: "Reclaim space used by reproducible build artifacts.",
            riskLevel: .safe,
            estimatedRecoverableBytes: 4_096
        )

        return CleanupPlan(
            id: identifier(4),
            createdAt: timestamp,
            items: [item],
            estimatedRecoverableBytes: 4_096,
            isDryRun: true
        )
    }

    static func intelligenceResult() -> IntelligenceResult {
        IntelligenceResult(
            id: identifier(5),
            scanResultID: identifier(1),
            generatedAt: timestamp,
            explanations: [explanation()],
            recommendations: [recommendation()],
            unexplainedPaths: ["/Users/example/Unknown"]
        )
    }

    static func report() -> Report {
        Report(
            id: identifier(6),
            title: "Owly Storage Report",
            generatedAt: timestamp,
            scanResult: scanResult(),
            intelligenceResult: intelligenceResult(),
            cleanupPlan: cleanupPlan()
        )
    }
}

@discardableResult
func assertCodableRoundTrip<Value>(
    _ value: Value,
    file: StaticString = #filePath,
    line: UInt = #line
) throws -> [String: Any] where Value: Codable & Equatable & Hashable {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]

    let data = try encoder.encode(value)
    let decoded = try JSONDecoder().decode(Value.self, from: data)
    let json = try XCTUnwrap(
        JSONSerialization.jsonObject(with: data) as? [String: Any],
        file: file,
        line: line
    )

    XCTAssertEqual(decoded, value, file: file, line: line)
    XCTAssertEqual(Set([value, decoded]).count, 1, file: file, line: line)
    return json
}

func assertDistinctHashableValues<Value>(
    _ first: Value,
    _ second: Value,
    file: StaticString = #filePath,
    line: UInt = #line
) where Value: Equatable & Hashable {
    XCTAssertNotEqual(first, second, file: file, line: line)
    XCTAssertEqual(Set([first, second]).count, 2, file: file, line: line)
}
