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
}
