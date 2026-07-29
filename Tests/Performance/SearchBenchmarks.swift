import XCTest

@testable import StorageCLI

final class SearchBenchmarks: XCTestCase {
    func testSearchCommandAcrossRepresentativeSizes() throws {
        for size in BenchmarkDatasetSizes.representative {
            let dataset = SyntheticBenchmarkDataset(nodeCount: size)
            let result = try benchmarkCommand(
                target: .searchCommand,
                dataset: dataset,
                arguments: [
                    "search",
                    "node-000001",
                    "--json",
                ]
            )

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }
}
