import Foundation

struct FoundationPackRule {
    let id: String
    let path: String
    let recommendation: String
    let category: String

    init(
        id: String,
        path: String,
        recommendation: String = "safe",
        category: String = "cache"
    ) {
        self.id = id
        self.path = path
        self.recommendation = recommendation
        self.category = category
    }
}

struct InvalidManifestScenario {
    let name: String
    let diagnosticCode: String
    let mutation: (inout [String: Any]) -> Void
}

final class RulePackFixtureSuite {
    let target: URL

    private let workspace: RuleFixtureWorkspace
    private let packsDirectory: URL

    init(workspace: RuleFixtureWorkspace) throws {
        self.workspace = workspace
        target = workspace.root.appendingPathComponent("pack-suite", isDirectory: true)
        packsDirectory = target.appendingPathComponent("packs", isDirectory: true)
        try FileManager.default.createDirectory(
            at: packsDirectory,
            withIntermediateDirectories: true
        )
    }

    @discardableResult
    func createPack(
        directory: String,
        identifier: String,
        minimumOwlyVersion: String = "2.0.0",
        rules: [FoundationPackRule] = [],
        manifestMutation: ((inout [String: Any]) -> Void)? = nil
    ) throws -> URL {
        let pack = packsDirectory.appendingPathComponent(directory, isDirectory: true)
        let rulesDirectory = pack.appendingPathComponent("rules", isDirectory: true)
        try FileManager.default.createDirectory(
            at: rulesDirectory,
            withIntermediateDirectories: true
        )
        var manifest: [String: Any] = [
            "schemaVersion": 1,
            "id": identifier,
            "name": identifier,
            "version": "1.0.0",
            "description": "Synthetic Rule Pack foundation fixture.",
            "author": "Owly tests",
            "license": "MIT",
            "homepage": "https://example.com/\(identifier)",
            "minimumOwlyVersion": minimumOwlyVersion,
        ]
        manifestMutation?(&manifest)
        try writeJSON(manifest, to: pack.appendingPathComponent("manifest.json"))
        for (index, rule) in rules.enumerated() {
            try workspace.writeRule(
                id: rule.id,
                path: rule.path,
                recommendation: rule.recommendation,
                category: rule.category,
                filename: String(format: "%02d-%@.json", index + 1, rule.id),
                directory: rulesDirectory
            )
        }
        return pack
    }

    func writeFixtures(
        _ fixtures: [[String: Any]],
        at fixtureTarget: URL? = nil
    ) throws {
        let destination = fixtureTarget ?? target
        try workspace.writeFixtures(
            fixtures,
            filename: "rule-packs.fixtures.json",
            directory: destination.appendingPathComponent("fixtures", isDirectory: true)
        )
    }

    private func writeJSON(_ value: Any, to file: URL) throws {
        let data = try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys])
        try data.write(to: file)
    }
}
