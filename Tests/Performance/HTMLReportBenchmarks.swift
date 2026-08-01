import XCTest

@testable import StorageCLI

final class HTMLReportBenchmarks: XCTestCase {
    func testHTMLReportAcrossRepresentativeSizes() throws {
        for size in BenchmarkDatasetSizes.representative {
            let dataset = SyntheticBenchmarkDataset(nodeCount: size)
            let analysis = try dataset.analysis()
            let report = ReportBuilder().build(
                from: analysis,
                generatedAt: SyntheticBenchmarkDataset.generatedAt
            )
            let result = try BenchmarkHarness.measure(
                target: .htmlReportGeneration,
                datasetSize: size
            ) {
                let document = HTMLReportBuilder().build(
                    report: report,
                    from: analysis
                )
                let html = try HTMLReportRenderer().render(document)
                return BenchmarkHarness.stableChecksum(html)
            }

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }
}
