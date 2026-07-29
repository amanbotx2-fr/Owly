import Foundation
import XCTest

@testable import StorageCLI

final class ReportBenchmarks: XCTestCase {
    func testReportGenerationAcrossRepresentativeSizes() throws {
        for size in BenchmarkDatasetSizes.representative {
            let dataset = SyntheticBenchmarkDataset(nodeCount: size)
            let analysis = try dataset.analysis()
            let cleanupPlan = CleanupPlanner().plan(
                from: analysis,
                isDryRun: true
            )
            let result = try BenchmarkHarness.measure(
                target: .reportGeneration,
                datasetSize: size
            ) {
                let document = ReportBuilder().build(
                    from: analysis,
                    cleanupPlan: cleanupPlan,
                    generatedAt: SyntheticBenchmarkDataset.generatedAt
                )
                let markdown = try MarkdownReportRenderer(
                    verbose: true
                ).render(document)
                let json = try JSONReportRenderer().render(document)
                let csv = try CSVReportRenderer().render(document)
                return BenchmarkHarness.stableChecksum(
                    markdown + json + csv
                )
            }

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }

    func testPerformanceModelsRoundTripAndDetectRegression() throws {
        let baseline = report(throughput: 1_000)
        let current = report(throughput: 700)
        let data = try JSONEncoder().encode(current)

        XCTAssertEqual(
            try JSONDecoder().decode(
                PerformanceReport.self,
                from: data
            ),
            current
        )
        let regressions = current.significantRegressions(
            comparedTo: baseline,
            allowedSlowdown: 0.2
        )
        let regression = try XCTUnwrap(regressions.first)

        XCTAssertEqual(regressions.count, 1)
        XCTAssertEqual(regression.target, .scanner)
        XCTAssertEqual(regression.datasetSize, 1_000)
        XCTAssertEqual(regression.baselineUnitsPerSecond, 1_000)
        XCTAssertEqual(regression.currentUnitsPerSecond, 700)
        XCTAssertEqual(regression.slowdown, 0.3, accuracy: 0.000_001)
        XCTAssertEqual(
            current.significantRegressions(
                comparedTo: report(
                    throughput: 1_000,
                    architecture: "x86_64"
                ),
                allowedSlowdown: 0
            ),
            []
        )
    }

    private func report(
        throughput: Double,
        architecture: String = "arm64"
    ) -> PerformanceReport {
        PerformanceReport(
            generatedAt: SyntheticBenchmarkDataset.generatedAt,
            environment: PerformanceEnvironment(
                platform: "macOS",
                architecture: architecture,
                buildConfiguration: "release"
            ),
            results: [
                BenchmarkResult(
                    target: .scanner,
                    datasetSize: 1_000,
                    metrics: PerformanceMetrics(
                        totalDurationSeconds: 1_000 / throughput,
                        iterations: 1,
                        processedUnits: 1_000
                    ),
                    checksum: 42
                )
            ]
        )
    }
}
