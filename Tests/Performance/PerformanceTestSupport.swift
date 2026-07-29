import Darwin
import Dispatch
import Foundation
import XCTest

@testable import StorageCLI
@testable import StorageCore

enum BenchmarkHarness {
    static func measure(
        target: BenchmarkTarget,
        datasetSize: Int,
        operation: () throws -> UInt64
    ) rethrows -> BenchmarkResult {
        let iterations = BenchmarkDatasetSizes.iterations(for: datasetSize)
        var checksum = UInt64(14_695_981_039_346_656_037)
        let startedAt = DispatchTime.now().uptimeNanoseconds

        for _ in 0..<iterations {
            checksum = consume(
                checksum,
                try operation()
            )
        }

        return result(
            target: target,
            datasetSize: datasetSize,
            iterations: iterations,
            startedAt: startedAt,
            checksum: checksum
        )
    }

    static func measureAsync(
        target: BenchmarkTarget,
        datasetSize: Int,
        operation: () async throws -> UInt64
    ) async rethrows -> BenchmarkResult {
        let iterations = BenchmarkDatasetSizes.iterations(for: datasetSize)
        var checksum = UInt64(14_695_981_039_346_656_037)
        let startedAt = DispatchTime.now().uptimeNanoseconds

        for _ in 0..<iterations {
            checksum = consume(
                checksum,
                try await operation()
            )
        }

        return result(
            target: target,
            datasetSize: datasetSize,
            iterations: iterations,
            startedAt: startedAt,
            checksum: checksum
        )
    }

    static func assertValid(
        _ result: BenchmarkResult,
        expectedDatasetSize: Int,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertEqual(
            result.datasetSize,
            UInt64(expectedDatasetSize),
            file: file,
            line: line
        )
        XCTAssertGreaterThan(
            result.metrics.totalDurationSeconds,
            0,
            file: file,
            line: line
        )
        XCTAssertTrue(
            result.metrics.unitsPerSecond.isFinite,
            file: file,
            line: line
        )
        XCTAssertGreaterThan(
            result.metrics.unitsPerSecond,
            0,
            file: file,
            line: line
        )
        XCTAssertLessThan(
            result.metrics.averageDurationSeconds,
            120,
            file: file,
            line: line
        )
        XCTAssertGreaterThan(
            result.metrics.peakResidentMemoryBytes ?? 0,
            0,
            file: file,
            line: line
        )
        print(summary(result))
    }

    static func stableChecksum(_ value: String) -> UInt64 {
        value.utf8.reduce(UInt64(14_695_981_039_346_656_037)) {
            consume($0, UInt64($1))
        }
    }

    private static func result(
        target: BenchmarkTarget,
        datasetSize: Int,
        iterations: UInt64,
        startedAt: UInt64,
        checksum: UInt64
    ) -> BenchmarkResult {
        let completedAt = DispatchTime.now().uptimeNanoseconds
        let elapsedNanoseconds = completedAt >= startedAt ? completedAt - startedAt : 0
        let duration = Double(elapsedNanoseconds) / 1_000_000_000
        let processedUnits = multiplyingWithoutOverflow(
            UInt64(datasetSize),
            iterations
        )

        return BenchmarkResult(
            target: target,
            datasetSize: UInt64(datasetSize),
            metrics: PerformanceMetrics(
                totalDurationSeconds: duration,
                iterations: iterations,
                processedUnits: processedUnits,
                peakResidentMemoryBytes: peakResidentMemoryBytes()
            ),
            checksum: checksum
        )
    }

    private static func consume(
        _ accumulated: UInt64,
        _ value: UInt64
    ) -> UInt64 {
        (accumulated ^ value) &* 1_099_511_628_211
    }

    private static func multiplyingWithoutOverflow(
        _ first: UInt64,
        _ second: UInt64
    ) -> UInt64 {
        let (product, overflow) = first.multipliedReportingOverflow(by: second)
        return overflow ? UInt64.max : product
    }

    private static func peakResidentMemoryBytes() -> UInt64? {
        var usage = rusage()
        guard getrusage(RUSAGE_SELF, &usage) == 0 else {
            return nil
        }
        return UInt64(max(0, usage.ru_maxrss))
    }

    private static func summary(_ result: BenchmarkResult) -> String {
        let milliseconds = result.metrics.averageDurationSeconds * 1_000
        let memory = Double(result.metrics.peakResidentMemoryBytes ?? 0) / 1_048_576
        return String(
            format:
                "PERF target=%@ size=%llu iterations=%llu average_ms=%.3f "
                + "units_per_second=%.0f peak_mb=%.1f checksum=%llu",
            result.target.rawValue,
            result.datasetSize,
            result.metrics.iterations,
            milliseconds,
            result.metrics.unitsPerSecond,
            memory,
            result.checksum
        )
    }
}

enum PerformanceTestError: Error {
    case asynchronousOperationTimedOut
    case missingAsynchronousResult
}

private final class PerformanceResultBox<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var storedResult: Result<Value, any Error>?

    func store(_ result: Result<Value, any Error>) {
        lock.lock()
        storedResult = result
        lock.unlock()
    }

    func result() -> Result<Value, any Error>? {
        lock.lock()
        defer { lock.unlock() }
        return storedResult
    }
}

func waitForPerformanceResult<Value>(
    timeout: TimeInterval = 300,
    operation: @escaping @Sendable () async throws -> Value
) throws -> Value where Value: Sendable {
    let semaphore = DispatchSemaphore(value: 0)
    let resultBox = PerformanceResultBox<Value>()

    Task.detached {
        do {
            resultBox.store(.success(try await operation()))
        } catch {
            resultBox.store(.failure(error))
        }
        semaphore.signal()
    }

    guard semaphore.wait(timeout: .now() + timeout) == .success else {
        throw PerformanceTestError.asynchronousOperationTimedOut
    }
    guard let result = resultBox.result() else {
        throw PerformanceTestError.missingAsynchronousResult
    }
    return try result.get()
}

func benchmarkEngine(
    for dataset: SyntheticBenchmarkDataset
) -> StorageEngine {
    StorageEngine(
        configuration: StorageEngineConfiguration(
            ruleSource: .provided(dataset.rules)
        ),
        scanner: BenchmarkScannerStub(result: dataset.scanResult),
        resultIdentifier: {
            SyntheticBenchmarkDataset.intelligenceIdentifier
        },
        currentDate: {
            SyntheticBenchmarkDataset.generatedAt
        }
    )
}

func benchmarkCLI(
    for dataset: SyntheticBenchmarkDataset
) -> OwlyCLI {
    OwlyCLI(
        context: CLIContext(
            configuration: CLIConfiguration(),
            engine: benchmarkEngine(for: dataset),
            currentDirectory: URL(
                fileURLWithPath: SyntheticBenchmarkDataset.rootPath,
                isDirectory: true
            ),
            currentDate: {
                SyntheticBenchmarkDataset.generatedAt
            },
            progressWriter: SilentScanProgressWriter()
        )
    )
}

func benchmarkCommand(
    target: BenchmarkTarget,
    dataset: SyntheticBenchmarkDataset,
    arguments: [String]
) throws -> BenchmarkResult {
    let cli = benchmarkCLI(for: dataset)

    return try waitForPerformanceResult {
        try await BenchmarkHarness.measureAsync(
            target: target,
            datasetSize: dataset.nodeCount
        ) {
            let execution = await cli.run(arguments: arguments)
            guard execution.exitCode == .success else {
                throw CLIError.internalFailure
            }
            return BenchmarkHarness.stableChecksum(execution.output)
        }
    }
}
