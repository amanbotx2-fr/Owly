/// Stable benchmark targets covered by Owly's performance framework.
public enum BenchmarkTarget: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Filesystem discovery and folder aggregation.
    case scanner

    /// Immutable Tree construction and index creation.
    case treeConstruction = "tree-construction"

    /// Declarative Rule compilation.
    case ruleCompilation = "rule-compilation"

    /// Custom-rule collection parsing and validation without compilation.
    case ruleValidation = "rule-validation"

    /// Installed Rule Pack discovery, manifest validation, and rule merging.
    case rulePackLoading = "rule-pack-loading"

    /// One-time persistent configuration parsing, validation, and resolution.
    case configurationLoading = "configuration-loading"

    /// Application attribution over completed in-memory analysis data.
    case storageAttribution = "storage-attribution"

    /// Compiled Rule resolution over a Tree.
    case ruleResolution = "rule-resolution"

    /// Structured Intelligence generation.
    case intelligenceGeneration = "intelligence-generation"

    /// Complete StorageEngine façade analysis.
    case storageEngineAnalysis = "storage-engine-analysis"

    /// Complete `owly scan` command execution.
    case scanCommand = "scan-command"

    /// Complete `owly doctor` command execution.
    case doctorCommand = "doctor-command"

    /// Complete `owly explain` command execution.
    case explainCommand = "explain-command"

    /// Complete `owly search` command execution.
    case searchCommand = "search-command"

    /// Complete dry-run `owly clean` command execution.
    case cleanDryRun = "clean-dry-run"

    /// Deterministic cleanup planning over an existing analysis.
    case cleanupPlanning = "cleanup-planning"

    /// Report document construction and rendering.
    case reportGeneration = "report-generation"

    /// Standalone HTML projection, chart generation, and rendering.
    case htmlReportGeneration = "html-report-generation"
}

/// One measured result for a target and deterministic dataset size.
public struct BenchmarkResult: Codable, Equatable, Hashable, Sendable {
    /// The operation represented by this result.
    public let target: BenchmarkTarget

    /// Number of synthetic nodes or rules in the source dataset.
    public let datasetSize: UInt64

    /// Captured timing, throughput, and optional memory values.
    public let metrics: PerformanceMetrics

    /// Stable output checksum used to prove measured work was consumed.
    public let checksum: UInt64

    /// Creates one immutable benchmark result.
    public init(
        target: BenchmarkTarget,
        datasetSize: UInt64,
        metrics: PerformanceMetrics,
        checksum: UInt64
    ) {
        self.target = target
        self.datasetSize = datasetSize
        self.metrics = metrics
        self.checksum = checksum
    }
}
