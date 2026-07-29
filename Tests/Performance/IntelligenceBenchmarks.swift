import XCTest

@testable import StorageCore

final class IntelligenceBenchmarks: XCTestCase {
    func testIntelligenceGenerationAcrossRepresentativeSizes() throws {
        for size in BenchmarkDatasetSizes.representative {
            let dataset = SyntheticBenchmarkDataset(nodeCount: size)
            let tree = Tree(root: dataset.root)
            let rules = try RuleCompiler().compile(dataset.rules)
            let resolutions = try RuleConflictResolver().resolve(
                matches: RuleResolver().resolve(
                    tree: tree,
                    rules: rules
                ),
                rules: rules
            )
            let engine = IntelligenceEngine(
                resultID: SyntheticBenchmarkDataset.intelligenceIdentifier,
                scanResultID: SyntheticBenchmarkDataset.scanIdentifier,
                generatedAt: SyntheticBenchmarkDataset.generatedAt
            )
            let result = try BenchmarkHarness.measure(
                target: .intelligenceGeneration,
                datasetSize: size
            ) {
                let intelligence = try engine.analyze(
                    tree: tree,
                    resolutions: resolutions
                )
                return UInt64(
                    intelligence.analyses.count
                        + intelligence.unexplainedPaths.count
                )
            }

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }
}
