import Foundation

/// Strongly typed failures produced while the storage façade orchestrates existing engines.
public enum StorageEngineError: Error, Equatable, Sendable {
    /// The scanner rejected or could not inspect the requested path.
    case scanner(ScannerError)

    /// Declarative rules could not be loaded or validated.
    case ruleLoading(RuleError)

    /// A validated rule could not be compiled into reusable patterns.
    case ruleCompilation(RuleResolverError)

    /// Complete rule matches could not be reduced to final resolutions.
    case ruleResolution(RuleConflictResolverError)

    /// Final resolutions were inconsistent with the immutable tree.
    case intelligence(IntelligenceError)

    /// A dependency failed with an error outside its documented typed contract.
    case unexpected(stage: Stage)

    /// The orchestration stage at which an unexpected dependency failure occurred.
    public enum Stage: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
        /// Filesystem discovery.
        case scanning

        /// Bundled rule loading.
        case ruleLoading = "rule-loading"

        /// Rule compilation.
        case ruleCompilation = "rule-compilation"

        /// Rule conflict resolution.
        case ruleResolution = "rule-resolution"

        /// Intelligence generation.
        case intelligence
    }
}

extension StorageEngineError: LocalizedError {
    /// A stable user-facing description that never exposes raw implementation errors.
    public var errorDescription: String? {
        switch self {
        case .scanner(let error):
            error.errorDescription ?? "Filesystem discovery failed."
        case .ruleLoading(let error):
            error.errorDescription ?? "Storage rules could not be loaded."
        case .ruleCompilation(let error):
            error.errorDescription ?? "Storage rules could not be compiled."
        case .ruleResolution(let error):
            error.errorDescription ?? "Storage rules could not be resolved."
        case .intelligence(let error):
            error.errorDescription ?? "Storage intelligence could not be generated."
        case .unexpected(let stage):
            "Storage analysis failed during \(stage.rawValue)."
        }
    }
}
