/// Output formats supported by `owly report`.
public enum ReportFormat: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// GitHub-compatible human-readable Markdown.
    case markdown

    /// Versioned deterministic JSON.
    case json

    /// RFC 4180 spreadsheet-oriented CSV.
    case csv

    /// Standalone responsive HTML with embedded assets.
    case html
}

/// One immutable report projection consumed unchanged by every renderer.
public struct ReportDocument: Codable, Equatable, Hashable, Sendable {
    /// The current report JSON schema version.
    public static let currentSchemaVersion = 1

    /// The version of this report document contract.
    public let schemaVersion: Int

    /// Stable command discriminator.
    public let command: String

    /// Report provenance and title.
    public let metadata: ReportMetadata

    /// Stable section order, including optional sections only when present.
    public let sections: [ReportSection]

    /// Existing storage aggregates produced by the Doctor projection.
    public let storage: DoctorStorageOutput

    /// Existing deterministic health assessment.
    public let health: ReportHealthSummary

    /// Existing structured recommendation counts.
    public let recommendations: DoctorRecommendationSummaryOutput

    /// Existing declared risk counts.
    public let risks: DoctorRiskSummaryOutput

    /// Cleanup-plan totals when a plan was supplied.
    public let cleanup: ReportCleanupSummary?

    /// Existing classification coverage and confidence counts.
    public let statistics: ReportAnalysisStatistics

    /// Analyzed nodes in deterministic full-path order.
    public let analyses: [ReportAnalysisRow]

    /// Creates an immutable version-one report document.
    public init(
        metadata: ReportMetadata,
        sections: [ReportSection],
        storage: DoctorStorageOutput,
        health: ReportHealthSummary,
        recommendations: DoctorRecommendationSummaryOutput,
        risks: DoctorRiskSummaryOutput,
        cleanup: ReportCleanupSummary?,
        statistics: ReportAnalysisStatistics,
        analyses: [ReportAnalysisRow]
    ) {
        schemaVersion = Self.currentSchemaVersion
        command = "report"
        self.metadata = metadata
        self.sections = sections
        self.storage = storage
        self.health = health
        self.recommendations = recommendations
        self.risks = risks
        self.cleanup = cleanup
        self.statistics = statistics
        self.analyses = analyses
    }
}

/// A pure presentation component that consumes one completed report document.
public protocol ReportRenderer: Sendable {
    /// Renders a report without performing analysis or mutation.
    func render(_ document: ReportDocument) throws -> String
}
