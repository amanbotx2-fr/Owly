import Foundation
import XCTest

@testable import StorageCore

final class RuleBenchmarks: XCTestCase {
    func testRuleCompilationAcrossRepresentativeSizes() throws {
        for size in BenchmarkDatasetSizes.representative {
            let rules = SyntheticBenchmarkDataset.compilationRules(
                count: size
            )
            let result = try BenchmarkHarness.measure(
                target: .ruleCompilation,
                datasetSize: size
            ) {
                let compiled = try RuleCompiler().compile(rules)
                return UInt64(
                    compiled.reduce(0) {
                        $0 + $1.patterns.count
                    }
                )
            }

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }

    func testRuleResolutionAcrossRepresentativeSizes() throws {
        let rules = try RuleCompiler().compile(
            SyntheticBenchmarkDataset.resolutionRules()
        )

        for size in BenchmarkDatasetSizes.representative {
            let dataset = SyntheticBenchmarkDataset(nodeCount: size)
            let tree = Tree(root: dataset.root)
            let result = BenchmarkHarness.measure(
                target: .ruleResolution,
                datasetSize: size
            ) {
                UInt64(
                    RuleResolver().resolve(
                        tree: tree,
                        rules: rules
                    ).count
                )
            }

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }

    func testRuleFileDiscoveryValidationCompilationAndIndexingAtScale() throws {
        for size in [100, 500] {
            let directory = FileManager.default.temporaryDirectory
                .appendingPathComponent(
                    "OwlyRuleLoadingBenchmark-\(size)-\(UUID().uuidString)",
                    isDirectory: true
                )
            try FileManager.default.createDirectory(
                at: directory,
                withIntermediateDirectories: true
            )
            defer {
                try? FileManager.default.removeItem(at: directory)
            }

            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]

            for index in 0..<size {
                let ruleFile = makeRuleFile(index: index)
                let filename = String(format: "rule-%04d.json", index)
                try encoder.encode(ruleFile).write(
                    to: directory.appendingPathComponent(filename)
                )
            }

            let result = try BenchmarkHarness.measure(
                target: .ruleCompilation,
                datasetSize: size
            ) {
                let registry = try RuleLoader().loadRegistry(in: directory)
                let lastIndex =
                    registry.index(
                        forIdentifier: "benchmark-rule-\(size - 1)"
                    )?.rawValue ?? 0
                let patternCount = registry.compiledRules.reduce(0) {
                    $0 + $1.patterns.count
                }
                return UInt64(registry.count + lastIndex + patternCount)
            }

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }

    func testBundledKnowledgeBaseRegistryLoading() throws {
        let initialRegistry = try RuleLoader().loadBundledRegistry()
        let ruleCount = initialRegistry.count
        let patternCount = initialRegistry.compiledRules.reduce(0) {
            $0 + $1.patterns.count
        }

        XCTAssertEqual(ruleCount, 182)
        XCTAssertEqual(patternCount, 384)

        let result = try BenchmarkHarness.measure(
            target: .ruleCompilation,
            datasetSize: ruleCount
        ) {
            let registry = try RuleLoader().loadBundledRegistry()
            return UInt64(
                registry.compiledRules.reduce(registry.count) {
                    $0 + $1.patterns.count
                }
            )
        }

        BenchmarkHarness.assertValid(
            result,
            expectedDatasetSize: ruleCount
        )
    }

    func testBundledKnowledgeBaseResolutionAtScale() throws {
        let size = 100_000
        let registry = try RuleLoader().loadBundledRegistry()

        XCTAssertEqual(registry.count, 182)

        let tree = Tree(root: SyntheticBenchmarkDataset(nodeCount: size).root)
        let result = BenchmarkHarness.measure(
            target: .ruleResolution,
            datasetSize: size
        ) {
            UInt64(
                RuleResolver().resolve(
                    tree: tree,
                    rules: registry.compiledRules,
                    additionalCandidatePath: { _ in
                        "~/Library/Caches/Google/Chrome/benchmark-entry"
                    }
                ).count
            )
        }

        BenchmarkHarness.assertValid(
            result,
            expectedDatasetSize: size
        )
    }

    func testCustomRuleStartupLoadingAtScale() throws {
        let size = 500
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "OwlyCustomRuleBenchmark-\(UUID().uuidString)",
                isDirectory: true
            )
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        defer {
            try? FileManager.default.removeItem(at: directory)
        }

        for index in 0..<size {
            let document = """
                id: custom-benchmark-\(index)
                match:
                  path: /custom/benchmark/\(index)
                recommendation: safe
                confidence: 95
                """
            let filename = String(format: "%04d.yaml", index)
            try Data(document.utf8).write(
                to: directory.appendingPathComponent(filename)
            )
        }
        let builtInRegistry = try RuleLoader().loadBundledRegistry()

        let result = BenchmarkHarness.measure(
            target: .ruleCompilation,
            datasetSize: size
        ) {
            let runtime = CustomRuleLoader().load(
                builtInRegistry: builtInRegistry,
                from: directory
            )
            return UInt64(runtime.registry.count + runtime.report.loadedFiles.count)
        }

        BenchmarkHarness.assertValid(
            result,
            expectedDatasetSize: size
        )
    }

    func testCustomRuleValidationAtScale() throws {
        let size = 500
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "OwlyRuleValidationBenchmark-\(UUID().uuidString)",
                isDirectory: true
            )
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: directory)
        }

        for index in 0..<size {
            let document = """
                id: validation-benchmark-\(index)
                match:
                  path: /validation/benchmark/\(index)
                recommendation: safe
                """
            try Data(document.utf8).write(
                to: directory.appendingPathComponent(String(format: "%04d.yaml", index))
            )
        }

        let result = try BenchmarkHarness.measure(
            target: .ruleValidation,
            datasetSize: size
        ) {
            let report = try CustomRuleCollectionValidator().validate(at: directory)
            return UInt64(report.fileCount + report.ruleCount + report.errorCount)
        }

        BenchmarkHarness.assertValid(result, expectedDatasetSize: size)
    }

    private func makeRuleFile(index: Int) -> RuleFile {
        RuleFile(
            id: "benchmark-rule-\(index)",
            schemaVersion: .version2,
            application: "Benchmark Application \(index % 20)",
            owner: "Owly",
            category: index.isMultiple(of: 2) ? .cache : .logs,
            purpose: "Measures deterministic rule loading.",
            explanation: "This synthetic rule is used only by the benchmark suite.",
            riskLevel: .safe,
            cleanupStrategy: "Discard synthetic benchmark data.",
            confidence: 1,
            safeToDelete: true,
            pathPatterns: ["/benchmark/rules/\(index)"],
            references: nil,
            displayName: "Benchmark Rule \(index)",
            version: "1.0.0",
            author: "Owly contributors",
            supportedMacOSVersions: SupportedMacOSVersions(minimum: "13.0"),
            description: "Synthetic rule-loading benchmark metadata.",
            priority: index % 1_001
        )
    }
}
