import Foundation

@testable import StorageCore

enum RuleFixtures {
    static func ruleFile(
        id: String = "xcode-derived-data",
        schemaVersion: RuleVersion = .version1,
        application: String = "Xcode",
        owner: String = "Apple",
        category: RuleCategory = .buildArtifact,
        purpose: String = "Stores intermediate build products.",
        explanation: String = "Xcode recreates Derived Data while building projects.",
        riskLevel: RiskLevel = .safe,
        cleanupStrategy: String = "Remove selected Derived Data directories.",
        confidence: Double = 0.98,
        safeToDelete: Bool = true,
        pathPatterns: [String] = ["~/Library/Developer/Xcode/DerivedData/"],
        references: [String]? = ["https://developer.apple.com/documentation/xcode"],
        displayName: String? = nil,
        version: String? = nil,
        author: String? = nil,
        supportedMacOSVersions: SupportedMacOSVersions? = nil,
        description: String? = nil,
        priority: Int? = nil
    ) -> RuleFile {
        RuleFile(
            id: id,
            schemaVersion: schemaVersion,
            application: application,
            owner: owner,
            category: category,
            purpose: purpose,
            explanation: explanation,
            riskLevel: riskLevel,
            cleanupStrategy: cleanupStrategy,
            confidence: confidence,
            safeToDelete: safeToDelete,
            pathPatterns: pathPatterns,
            references: references,
            displayName: displayName,
            version: version,
            author: author,
            supportedMacOSVersions: supportedMacOSVersions,
            description: description,
            priority: priority
        )
    }

    static func version2RuleFile(
        id: String = "xcode-derived-data",
        application: String = "Xcode",
        owner: String = "Apple",
        category: RuleCategory = .buildArtifact,
        pathPatterns: [String] = ["~/Library/Developer/Xcode/DerivedData/"],
        displayName: String? = "Xcode Derived Data",
        version: String? = "1.0.0",
        author: String? = "Owly contributors",
        supportedMacOSVersions: SupportedMacOSVersions? = SupportedMacOSVersions(
            minimum: "13.0",
            maximum: "26.0"
        ),
        description: String? = "Reproducible Xcode build products.",
        priority: Int? = 100
    ) -> RuleFile {
        ruleFile(
            id: id,
            schemaVersion: .version2,
            application: application,
            owner: owner,
            category: category,
            pathPatterns: pathPatterns,
            displayName: displayName,
            version: version,
            author: author,
            supportedMacOSVersions: supportedMacOSVersions,
            description: description,
            priority: priority
        )
    }

    static func jsonData(
        id: String = "xcode-derived-data",
        schemaVersion: Int = 1,
        category: String = "build-artifact",
        riskLevel: String = "safe",
        removing removedFields: Set<String> = [],
        overrides: [String: Any] = [:]
    ) throws -> Data {
        var json: [String: Any] = [
            "id": id,
            "schemaVersion": schemaVersion,
            "application": "Xcode",
            "owner": "Apple",
            "category": category,
            "purpose": "Stores intermediate build products.",
            "explanation": "Xcode recreates Derived Data while building projects.",
            "riskLevel": riskLevel,
            "cleanupStrategy": "Remove selected Derived Data directories.",
            "confidence": 0.98,
            "safeToDelete": true,
            "pathPatterns": ["~/Library/Developer/Xcode/DerivedData/"],
            "references": ["https://developer.apple.com/documentation/xcode"],
        ]

        if schemaVersion == RuleVersion.version2.rawValue {
            json["displayName"] = "Xcode Derived Data"
            json["version"] = "1.0.0"
            json["author"] = "Owly contributors"
            json["supportedMacOSVersions"] = [
                "minimum": "13.0",
                "maximum": "26.0",
            ]
            json["description"] = "Reproducible Xcode build products."
            json["priority"] = 100
        }

        for field in removedFields {
            json.removeValue(forKey: field)
        }
        for (field, value) in overrides {
            json[field] = value
        }

        return try JSONSerialization.data(
            withJSONObject: json,
            options: [.sortedKeys]
        )
    }
}

final class RuleTestDirectory {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("OwlyRuleTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: url,
            withIntermediateDirectories: true
        )
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    @discardableResult
    func write(_ data: Data, to filename: String) throws -> URL {
        let fileURL = url.appendingPathComponent(filename, isDirectory: false)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: fileURL)
        return fileURL
    }
}
