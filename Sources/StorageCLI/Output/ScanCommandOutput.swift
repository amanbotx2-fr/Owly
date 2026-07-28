import Foundation
import StorageCore

/// Versioned machine-readable output produced by `owly scan`.
public struct ScanCommandOutput: Codable, Equatable, Hashable, Sendable {
    /// The current scan-output schema version.
    public static let currentSchemaVersion = 1

    /// The schema version used by this payload.
    public let schemaVersion: Int

    /// The stable command discriminator.
    public let command: String

    /// The standardized filesystem path that was scanned.
    public let path: String

    /// Command and scanner timing measurements.
    public let durations: ScanDurationOutput

    /// Logical, recoverable, and volume-capacity byte totals.
    public let storage: ScanStorageOutput

    /// Discovered and analyzed node counts.
    public let nodes: ScanNodeOutput

    /// Counts of every structured recommendation kind.
    public let recommendations: ScanRecommendationOutput

    /// The highest declared risk among analyzed nodes.
    public let highestRisk: ScanRiskOutput

    /// Creates a stable version-one scan payload.
    public init(
        path: String,
        durations: ScanDurationOutput,
        storage: ScanStorageOutput,
        nodes: ScanNodeOutput,
        recommendations: ScanRecommendationOutput,
        highestRisk: ScanRiskOutput
    ) {
        schemaVersion = Self.currentSchemaVersion
        command = "scan"
        self.path = path
        self.durations = durations
        self.storage = storage
        self.nodes = nodes
        self.recommendations = recommendations
        self.highestRisk = highestRisk
    }
}

/// Timing values in seconds for one complete scan command.
public struct ScanDurationOutput: Codable, Equatable, Hashable, Sendable {
    /// Complete command analysis duration.
    public let analysisSeconds: TimeInterval

    /// Filesystem discovery duration reported by the scanner.
    public let scanSeconds: TimeInterval

    /// Creates scan timing output.
    public init(analysisSeconds: TimeInterval, scanSeconds: TimeInterval) {
        self.analysisSeconds = analysisSeconds
        self.scanSeconds = scanSeconds
    }
}

/// Storage byte totals for one complete scan command.
public struct ScanStorageOutput: Codable, Equatable, Hashable, Sendable {
    /// Logical bytes represented by the scan tree.
    public let logicalBytes: UInt64

    /// Deterministically recoverable logical bytes.
    public let recoverableBytes: UInt64

    /// Total capacity of the scanned volume.
    public let volumeCapacityBytes: UInt64

    /// Used capacity of the scanned volume.
    public let volumeUsedBytes: UInt64

    /// Free capacity of the scanned volume.
    public let volumeFreeBytes: UInt64

    /// Creates storage output.
    public init(
        logicalBytes: UInt64,
        recoverableBytes: UInt64,
        volumeCapacityBytes: UInt64,
        volumeUsedBytes: UInt64,
        volumeFreeBytes: UInt64
    ) {
        self.logicalBytes = logicalBytes
        self.recoverableBytes = recoverableBytes
        self.volumeCapacityBytes = volumeCapacityBytes
        self.volumeUsedBytes = volumeUsedBytes
        self.volumeFreeBytes = volumeFreeBytes
    }
}

/// Node counts for one complete scan command.
public struct ScanNodeOutput: Codable, Equatable, Hashable, Sendable {
    /// All file and folder nodes.
    public let total: UInt64

    /// Discovered file nodes.
    public let files: UInt64

    /// Discovered folder nodes.
    public let folders: UInt64

    /// Nodes with deterministic intelligence.
    public let analyzed: UInt64

    /// Nodes without deterministic intelligence.
    public let unexplained: UInt64

    /// Creates node-count output.
    public init(
        total: UInt64,
        files: UInt64,
        folders: UInt64,
        analyzed: UInt64,
        unexplained: UInt64
    ) {
        self.total = total
        self.files = files
        self.folders = folders
        self.analyzed = analyzed
        self.unexplained = unexplained
    }
}

/// Recommendation counts for one complete scan command.
public struct ScanRecommendationOutput: Codable, Equatable, Hashable, Sendable {
    /// All structured recommendations.
    public let total: UInt64

    /// Recommendations to retain content.
    public let keep: UInt64

    /// Recommendations requiring review.
    public let review: UInt64

    /// Recommendations declared safe to clean.
    public let safeToClean: UInt64

    /// Recommendations requiring manual verification.
    public let requiresManualVerification: UInt64

    /// Recommendations for system-managed content.
    public let systemManaged: UInt64

    /// Creates recommendation-count output.
    public init(
        total: UInt64,
        keep: UInt64,
        review: UInt64,
        safeToClean: UInt64,
        requiresManualVerification: UInt64,
        systemManaged: UInt64
    ) {
        self.total = total
        self.keep = keep
        self.review = review
        self.safeToClean = safeToClean
        self.requiresManualVerification = requiresManualVerification
        self.systemManaged = systemManaged
    }
}

/// Stable highest-risk values used by scan output.
public enum ScanRiskOutput: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// No analyzed node supplied a risk level.
    case none

    /// Safe was the highest declared risk.
    case safe

    /// Review was the highest declared risk.
    case review

    /// Critical was the highest declared risk.
    case critical

    var title: String {
        switch self {
        case .none:
            "None"
        case .safe:
            "Safe"
        case .review:
            "Review"
        case .critical:
            "Critical"
        }
    }
}
