import Foundation

/// Immutable provenance and presentation metadata for one generated report.
public struct ReportMetadata: Codable, Equatable, Hashable, Sendable {
    /// The human-readable report title.
    public let title: String

    /// The time at which the report projection was generated.
    public let generatedAt: Date

    /// The root path represented by the source storage analysis.
    public let scannedPath: String

    /// Creates report metadata from existing analysis provenance.
    public init(
        title: String,
        generatedAt: Date,
        scannedPath: String
    ) {
        self.title = title
        self.generatedAt = generatedAt
        self.scannedPath = scannedPath
    }
}
