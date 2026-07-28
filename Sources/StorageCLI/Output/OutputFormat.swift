import ArgumentParser

/// Output representations supported by the Phase 7 command framework.
public enum OutputFormat: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Human-readable terminal text.
    case terminal

    /// Deterministic machine-readable JSON.
    case json
}

extension OutputFormat: ExpressibleByArgument {}
