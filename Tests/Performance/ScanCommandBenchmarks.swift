import XCTest

@testable import StorageCLI
@testable import StorageCore

final class ScanCommandBenchmarks: XCTestCase {
    func testStorageEngineAnalysisAcrossRepresentativeSizes() throws {
        try benchmarkEngineTarget()
    }

    func testScanCommandAcrossRepresentativeSizes() throws {
        try benchmarkCommandTarget(
            .scanCommand,
            arguments: ["scan", "--json", "--quiet"]
        )
    }

    func testDoctorCommandAcrossRepresentativeSizes() throws {
        try benchmarkCommandTarget(
            .doctorCommand,
            arguments: ["doctor", "--json", "--quiet"]
        )
    }

    func testExplainCommandAcrossRepresentativeSizes() throws {
        try benchmarkCommandTarget(
            .explainCommand,
            arguments: [
                "explain",
                SyntheticBenchmarkDataset.rootPath,
                "--json",
            ]
        )
    }

    func testCleanDryRunAcrossRepresentativeSizes() throws {
        try benchmarkCommandTarget(
            .cleanDryRun,
            arguments: ["clean", "--dry-run", "--json", "--quiet"]
        )
    }

    func testCleanupPlanningAcrossRepresentativeSizes() throws {
        for size in BenchmarkDatasetSizes.representative {
            let dataset = SyntheticBenchmarkDataset(nodeCount: size)
            let analysis = try dataset.analysis()
            let result = BenchmarkHarness.measure(
                target: .cleanupPlanning,
                datasetSize: size
            ) {
                UInt64(
                    CleanupPlanner().plan(
                        from: analysis,
                        isDryRun: true
                    ).items.count
                )
            }

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }

    private func benchmarkEngineTarget() throws {
        for size in BenchmarkDatasetSizes.representative {
            let dataset = SyntheticBenchmarkDataset(nodeCount: size)
            let engine = benchmarkEngine(for: dataset)
            let result = try waitForPerformanceResult {
                try await BenchmarkHarness.measureAsync(
                    target: .storageEngineAnalysis,
                    datasetSize: size
                ) {
                    let analysis = try await engine.analyze(
                        path: URL(
                            fileURLWithPath: SyntheticBenchmarkDataset.rootPath,
                            isDirectory: true
                        )
                    )
                    return UInt64(
                        analysis.intelligenceResult.analyses.count
                            + analysis.intelligenceResult.unexplainedPaths.count
                    )
                }
            }

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }

    private func benchmarkCommandTarget(
        _ target: BenchmarkTarget,
        arguments: [String]
    ) throws {
        for size in BenchmarkDatasetSizes.representative {
            let dataset = SyntheticBenchmarkDataset(nodeCount: size)
            let result = try benchmarkCommand(
                target: target,
                dataset: dataset,
                arguments: arguments
            )

            BenchmarkHarness.assertValid(
                result,
                expectedDatasetSize: size
            )
        }
    }
}
