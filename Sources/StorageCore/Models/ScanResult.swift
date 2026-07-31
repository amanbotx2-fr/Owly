import Foundation

/// The immutable output data produced by one completed storage scan.
public struct ScanResult: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The stable identifier of the scan.
    public let id: UUID

    /// The root of the scanned file and folder hierarchy.
    public let root: ScanNode

    /// Capacity and item-count totals for the scan.
    public let summary: StorageSummary

    /// The time at which the scan began.
    public let startedAt: Date

    /// The time at which the scan completed.
    public let completedAt: Date

    /// The measured scan duration in seconds.
    public let durationInSeconds: TimeInterval

    /// Permission diagnostics for descendants omitted from the completed scan.
    public let diagnostics: [ScannerDiagnostic]

    /// Creates the result data for a completed scan.
    public init(
        id: UUID,
        root: ScanNode,
        summary: StorageSummary,
        startedAt: Date,
        completedAt: Date,
        durationInSeconds: TimeInterval,
        diagnostics: [ScannerDiagnostic] = []
    ) {
        self.id = id
        self.root = root
        self.summary = summary
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.durationInSeconds = durationInSeconds
        self.diagnostics = diagnostics
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case root
        case summary
        case startedAt
        case completedAt
        case durationInSeconds
        case diagnostics
    }

    /// Decodes current results and results created before scanner diagnostics were introduced.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        root = try container.decode(ScanNode.self, forKey: .root)
        summary = try container.decode(StorageSummary.self, forKey: .summary)
        startedAt = try container.decode(Date.self, forKey: .startedAt)
        completedAt = try container.decode(Date.self, forKey: .completedAt)
        durationInSeconds = try container.decode(
            TimeInterval.self,
            forKey: .durationInSeconds
        )
        diagnostics =
            try container.decodeIfPresent(
                [ScannerDiagnostic].self,
                forKey: .diagnostics
            ) ?? []
    }

    /// Encodes scanner diagnostics only when protected descendants were omitted.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(root, forKey: .root)
        try container.encode(summary, forKey: .summary)
        try container.encode(startedAt, forKey: .startedAt)
        try container.encode(completedAt, forKey: .completedAt)
        try container.encode(durationInSeconds, forKey: .durationInSeconds)
        if !diagnostics.isEmpty {
            try container.encode(diagnostics, forKey: .diagnostics)
        }
    }
}
