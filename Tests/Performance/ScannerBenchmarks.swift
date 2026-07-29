import XCTest

@testable import StorageCore

final class ScannerBenchmarks: XCTestCase {
    func testSyntheticScannerAcrossRepresentativeSizes() throws {
        for size in BenchmarkDatasetSizes.representative {
            let dataset = SyntheticBenchmarkDataset(nodeCount: size)
            let fixture = try SyntheticScannerFixture(dataset: dataset)
            let scanner = fixture.scanner
            let scanURL = fixture.scanURL
            let result = try waitForPerformanceResult {
                try await BenchmarkHarness.measureAsync(
                    target: .scanner,
                    datasetSize: size
                ) {
                    let scan = try await scanner.scan(at: scanURL)
                    return scan.summary.fileCount + scan.summary.folderCount
                }
            }

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }
}
