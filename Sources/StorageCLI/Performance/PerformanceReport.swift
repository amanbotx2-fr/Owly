import Foundation

/// Environment metadata required to interpret a benchmark report.
public struct PerformanceEnvironment: Codable, Equatable, Hashable, Sendable {
    /// Operating-system identifier supplied by the benchmark runner.
    public let platform: String

    /// Processor architecture supplied by the benchmark runner.
    public let architecture: String

    /// Build configuration used for the measured executable.
    public let buildConfiguration: String

    /// Creates immutable benchmark environment metadata.
    public init(
        platform: String,
        architecture: String,
        buildConfiguration: String
    ) {
        self.platform = platform
        self.architecture = architecture
        self.buildConfiguration = buildConfiguration
    }
}

/// A significant throughput regression relative to a comparable baseline.
public struct PerformanceRegression: Codable, Equatable, Hashable, Sendable {
    /// The benchmark target whose throughput declined.
    public let target: BenchmarkTarget

    /// Dataset size shared by the baseline and current sample.
    public let datasetSize: UInt64

    /// Baseline logical throughput.
    public let baselineUnitsPerSecond: Double

    /// Current logical throughput.
    public let currentUnitsPerSecond: Double

    /// Fractional slowdown relative to the baseline.
    public let slowdown: Double
}

/// A versioned collection of deterministic benchmark results.
public struct PerformanceReport: Codable, Equatable, Hashable, Sendable {
    /// Current performance-report schema version.
    public static let currentSchemaVersion = 1

    /// Version of the persisted performance-report contract.
    public let schemaVersion: Int

    /// Time at which the benchmark run completed.
    public let generatedAt: Date

    /// Environment in which the measurements were collected.
    public let environment: PerformanceEnvironment

    /// Results in stable runner-defined target and dataset order.
    public let results: [BenchmarkResult]

    /// Creates a version-one performance report.
    public init(
        generatedAt: Date,
        environment: PerformanceEnvironment,
        results: [BenchmarkResult]
    ) {
        schemaVersion = Self.currentSchemaVersion
        self.generatedAt = generatedAt
        self.environment = environment
        self.results = results
    }

    /// Finds comparable samples whose throughput exceeds an allowed fractional slowdown.
    ///
    /// Reports should be compared only when their environment metadata is equivalent.
    public func significantRegressions(
        comparedTo baseline: PerformanceReport,
        allowedSlowdown: Double
    ) -> [PerformanceRegression] {
        guard environment == baseline.environment else {
            return []
        }

        let tolerance = max(0, allowedSlowdown)
        let baselineByKey = Dictionary(
            baseline.results.map {
                (BenchmarkKey(result: $0), $0)
            },
            uniquingKeysWith: { first, _ in first }
        )

        return results.compactMap { current in
            guard
                let previous = baselineByKey[BenchmarkKey(result: current)],
                previous.metrics.unitsPerSecond > 0,
                current.metrics.unitsPerSecond >= 0
            else {
                return nil
            }

            let slowdown =
                1
                - current.metrics.unitsPerSecond
                / previous.metrics.unitsPerSecond
            guard slowdown > tolerance else {
                return nil
            }

            return PerformanceRegression(
                target: current.target,
                datasetSize: current.datasetSize,
                baselineUnitsPerSecond: previous.metrics.unitsPerSecond,
                currentUnitsPerSecond: current.metrics.unitsPerSecond,
                slowdown: slowdown
            )
        }
    }
}

private struct BenchmarkKey: Hashable {
    let target: BenchmarkTarget
    let datasetSize: UInt64

    init(result: BenchmarkResult) {
        target = result.target
        datasetSize = result.datasetSize
    }
}
