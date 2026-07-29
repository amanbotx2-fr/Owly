import XCTest

@testable import StorageCore

final class TreeBenchmarks: XCTestCase {
    func testTreeConstructionAcrossRepresentativeSizes() throws {
        for size in BenchmarkDatasetSizes.representative {
            let dataset = SyntheticBenchmarkDataset(nodeCount: size)
            let result = BenchmarkHarness.measure(
                target: .treeConstruction,
                datasetSize: size
            ) {
                UInt64(Tree(root: dataset.root).count)
            }

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }

    func testSyntheticTreesAreDeterministic() {
        for size in BenchmarkDatasetSizes.representative {
            let first = SyntheticBenchmarkDataset(nodeCount: size)
            let second = SyntheticBenchmarkDataset(nodeCount: size)

            XCTAssertEqual(first.root, second.root)
            XCTAssertEqual(first.scanResult, second.scanResult)
            XCTAssertEqual(first.rules, second.rules)
        }
    }
}
