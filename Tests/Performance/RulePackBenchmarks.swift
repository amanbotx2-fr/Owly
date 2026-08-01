import Foundation
import XCTest

@testable import StorageCore

final class RulePackBenchmarks: XCTestCase {
    func testRulePackStartupLoadingAtScale() throws {
        let packCount = 25
        let rulesPerPack = 20
        let totalRules = packCount * rulesPerPack
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "OwlyRulePackBenchmark-\(UUID().uuidString)",
                isDirectory: true
            )
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: directory)
        }

        for packIndex in 0..<packCount {
            try createPack(
                index: packIndex,
                ruleCount: rulesPerPack,
                in: directory
            )
        }

        let result = BenchmarkHarness.measure(
            target: .rulePackLoading,
            datasetSize: totalRules
        ) {
            let loaded = PackLoader().load(
                baseRules: [],
                from: directory,
                currentOwlyVersion: "1.0.0"
            )
            return UInt64(loaded.rules.count + loaded.report.compatiblePackCount)
        }

        BenchmarkHarness.assertValid(result, expectedDatasetSize: totalRules)
    }

    private func createPack(
        index: Int,
        ruleCount: Int,
        in root: URL
    ) throws {
        let pack = root.appendingPathComponent(
            String(format: "%03d-pack", index),
            isDirectory: true
        )
        let rules = pack.appendingPathComponent("rules", isDirectory: true)
        try FileManager.default.createDirectory(at: rules, withIntermediateDirectories: true)
        let identifier = "owly-rules-benchmark-\(index)"
        let manifest = """
            {
              "schemaVersion": 1,
              "id": "\(identifier)",
              "name": "Benchmark Pack \(index)",
              "version": "1.0.0",
              "description": "Deterministic performance fixture.",
              "author": "Owly Tests",
              "license": "MIT",
              "homepage": "https://example.com/\(identifier)",
              "minimumOwlyVersion": "1.0.0"
            }
            """
        try Data(manifest.utf8).write(to: pack.appendingPathComponent("manifest.json"))

        for ruleIndex in 0..<ruleCount {
            let rule = """
                id: pack-\(index)-rule-\(ruleIndex)
                match:
                  path: /packs/\(index)/\(ruleIndex)
                recommendation: safe
                """
            try Data(rule.utf8).write(
                to: rules.appendingPathComponent(
                    String(format: "%03d.yaml", ruleIndex)
                )
            )
        }
    }
}
