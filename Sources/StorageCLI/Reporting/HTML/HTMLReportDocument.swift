import Foundation
import StorageCore

/// Immutable renderer-specific projection for one standalone HTML report.
struct HTMLReportDocument: Equatable, Sendable {
    /// Existing renderer-independent report summaries.
    let report: ReportDocument

    /// Completion time copied from the source scan.
    let scanCompletedAt: Date

    /// Owly version that generated this artifact.
    let owlyVersion: String

    /// Existing read-only coverage and rule analytics.
    let analytics: StorageAnalytics

    /// Existing application-level storage attribution.
    let attribution: ApplicationAttributionReport

    /// Application attribution joined to existing explainability values.
    let applications: [HTMLApplicationReport]

    /// Existing recoverable recommendations ordered by recovery and path.
    let largestRecoverableItems: [RecommendationExplanation]

    /// Existing scanner permission diagnostics in stable order.
    let warnings: [ScannerDiagnostic]

    /// Cached runtime rule-source counts.
    let ruleSources: HTMLRuleSourceSummary
}

/// One application and the existing rule explanations represented by its attribution.
struct HTMLApplicationReport: Equatable, Sendable {
    let attribution: ApplicationAttribution
    let explanations: [RecommendationExplanation]
}

/// Rule-source totals copied from the cached runtime registry report.
struct HTMLRuleSourceSummary: Equatable, Sendable {
    let builtInRules: UInt64
    let rulePacks: UInt64
    let packRules: UInt64
    let customRules: UInt64
    let overrides: UInt64
    let disabled: UInt64
}
