import XCTest

@testable import StorageCore

final class AttributionBenchmarks: XCTestCase {
    func testStorageAttributionAcrossRepresentativeSizes() throws {
        for size in BenchmarkDatasetSizes.representative {
            let dataset = SyntheticBenchmarkDataset(nodeCount: size)
            let analysis = try dataset.analysis()
            let result = BenchmarkHarness.measure(
                target: .storageAttribution,
                datasetSize: size
            ) {
                let report = StorageAttributionEngine().attribute(analysis)
                return report.applications.reduce(report.unattributedNodes) {
                    $0 &+ $1.matchedNodes &+ $1.unknownNodes &+ $1.totalBytes
                }
            }

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }
}
