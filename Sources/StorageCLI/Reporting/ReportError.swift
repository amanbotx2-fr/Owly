import Foundation

/// Strongly typed failures produced by report presentation and delivery.
public enum ReportError: Error, Equatable, Sendable {
    /// A renderer could not encode the immutable report document.
    case renderingFailed(format: ReportFormat)

    /// Rendered UTF-8 content could not be written to the requested path.
    case outputWriteFailed(path: String)

    /// A successfully written HTML report could not be opened by macOS.
    case outputOpenFailed(path: String)
}

extension ReportError: LocalizedError {
    /// A stable message that never exposes renderer or filesystem internals.
    public var errorDescription: String? {
        switch self {
        case .renderingFailed(let format):
            "Owly could not render the \(format.rawValue) report."
        case .outputWriteFailed(let path):
            "Owly could not write the report to '\(path)'."
        case .outputOpenFailed(let path):
            "Owly wrote the report but could not open '\(path)'."
        }
    }
}
