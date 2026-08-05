import Foundation
import StorageCore

@testable import StorageCLI

func ruleFixtureNoMatch(_ name: String, path: String) -> [String: Any] {
    [
        "name": name,
        "path": path,
        "expect": ["matches": false],
    ]
}

final class RuleFixtureWorkspace: @unchecked Sendable {
    let root: URL
    let rulesDirectory: URL
    let fixturesDirectory: URL

    init() throws {
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("OwlyRuleFixtures-\(UUID().uuidString)")
        rulesDirectory = root.appendingPathComponent("rules", isDirectory: true)
        fixturesDirectory = rulesDirectory.appendingPathComponent("fixtures", isDirectory: true)
        try FileManager.default.createDirectory(
            at: fixturesDirectory,
            withIntermediateDirectories: true
        )
    }

    deinit {
        try? FileManager.default.removeItem(at: root)
    }

    @discardableResult
    func writeRule(
        id: String,
        path: String,
        recommendation: String = "review",
        category: String = "other",
        confidence: Double = 0.9,
        purpose: String = "Synthetic fixture purpose.",
        explanation: String = "Synthetic fixture explanation.",
        cleanupStrategy: String = "Review the synthetic fixture before removal.",
        description: String = "Synthetic fixture rule.",
        filename: String? = nil,
        directory: URL? = nil
    ) throws -> URL {
        let risk =
            recommendation == "safe"
            ? "safe" : recommendation == "keep" ? "critical" : "review"
        let document: [String: Any] = [
            "schemaVersion": 2,
            "id": id,
            "match": ["path": path],
            "recommendation": recommendation,
            "confidence": confidence,
            "displayName": id,
            "application": "Fixture Application",
            "owner": "Fixture Owner",
            "category": category,
            "purpose": purpose,
            "explanation": explanation,
            "risk": risk,
            "cleanupStrategy": cleanupStrategy,
            "safeToDelete": recommendation == "safe",
            "version": "1.0.0",
            "author": "Owly tests",
            "supportedMacOSVersions": ["minimum": "13.0"],
            "description": description,
            "priority": 0,
        ]
        let targetDirectory = directory ?? rulesDirectory
        try FileManager.default.createDirectory(
            at: targetDirectory,
            withIntermediateDirectories: true
        )
        let file = targetDirectory.appendingPathComponent(filename ?? "\(id).json")
        try writeJSON(document, to: file)
        return file
    }

    func writeFixtures(
        _ fixtures: [[String: Any]],
        filename: String = "rules.fixtures.json",
        directory: URL? = nil
    ) throws {
        let targetDirectory = directory ?? fixturesDirectory
        try FileManager.default.createDirectory(
            at: targetDirectory,
            withIntermediateDirectories: true
        )
        try writeJSON(
            ["schemaVersion": 1, "fixtures": fixtures],
            to: targetDirectory.appendingPathComponent(filename)
        )
    }

    func writeRawFixture(_ value: String, filename: String) throws {
        try write(value, to: fixturesDirectory.appendingPathComponent(filename))
    }

    func makeRulePack() throws -> URL {
        let pack = root.appendingPathComponent("fixture-pack", isDirectory: true)
        let rules = pack.appendingPathComponent("rules", isDirectory: true)
        try FileManager.default.createDirectory(at: rules, withIntermediateDirectories: true)
        try writeJSON(packManifest(), to: pack.appendingPathComponent("manifest.json"))
        try writeRule(
            id: "fixture-pack-cache",
            path: "/fixture-harness/pack-cache",
            recommendation: "safe",
            category: "cache",
            filename: "cache.json",
            directory: rules
        )
        return pack
    }

    func makeCLI(clock: FixtureClock = FixtureClock()) -> OwlyCLI {
        OwlyCLI(
            context: CLIContext(
                configuration: CLIConfiguration(colorMode: .never),
                engine: StorageEngine(
                    configuration: StorageEngineConfiguration(ruleSource: .provided([]))
                ),
                currentDirectory: root,
                homeDirectory: root,
                currentDate: clock.now
            )
        )
    }

    func write(_ value: String, to file: URL) throws {
        try Data(value.utf8).write(to: file)
    }

    private func packManifest() -> [String: Any] {
        [
            "schemaVersion": 1,
            "id": "owly-rules-fixture-test",
            "name": "Fixture Pack",
            "version": "1.0.0",
            "description": "Synthetic fixture pack.",
            "author": "Owly tests",
            "license": "MIT",
            "homepage": "https://example.com/owly-fixtures",
            "minimumOwlyVersion": "2.0.0",
        ]
    }

    private func writeJSON(_ value: Any, to file: URL) throws {
        let data = try JSONSerialization.data(
            withJSONObject: value,
            options: [.sortedKeys]
        )
        try data.write(to: file)
    }
}

final class FixtureClock: @unchecked Sendable {
    private let lock = NSLock()
    private let step: TimeInterval
    private var callCount = 0

    init(step: TimeInterval = 0) {
        self.step = step
    }

    func now() -> Date {
        lock.lock()
        defer {
            callCount += 1
            lock.unlock()
        }
        return Date(timeIntervalSince1970: Double(callCount) * step)
    }
}
