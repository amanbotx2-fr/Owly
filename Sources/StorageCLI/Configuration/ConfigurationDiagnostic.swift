/// Severity of one persistent-configuration diagnostic.
enum ConfigurationDiagnosticSeverity: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case error
    case warning
    case info

    var sortOrder: Int {
        switch self {
        case .error: 0
        case .warning: 1
        case .info: 2
        }
    }
}

/// Stable machine-readable category for configuration validation.
enum ConfigurationDiagnosticCode: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case unreadableFile = "unreadable_file"
    case malformedYAML = "malformed_yaml"
    case duplicateKey = "duplicate_key"
    case unknownKey = "unknown_key"
    case unknownSection = "unknown_section"
    case invalidEnum = "invalid_enum"
    case invalidType = "invalid_type"
    case invalidValue = "invalid_value"
    case invalidEnvironment = "invalid_environment"
}

/// One deterministic configuration validation result.
struct ConfigurationDiagnostic: Codable, Equatable, Hashable, Sendable {
    let severity: ConfigurationDiagnosticSeverity
    let code: ConfigurationDiagnosticCode
    let key: String?
    let line: Int?
    let message: String

    static func ordered(
        _ diagnostics: [ConfigurationDiagnostic]
    ) -> [ConfigurationDiagnostic] {
        diagnostics.sorted { first, second in
            let firstLine = first.line ?? Int.max
            let secondLine = second.line ?? Int.max
            if firstLine != secondLine {
                return firstLine < secondLine
            }
            if (first.key ?? "") != (second.key ?? "") {
                return (first.key ?? "") < (second.key ?? "")
            }
            if first.severity.sortOrder != second.severity.sortOrder {
                return first.severity.sortOrder < second.severity.sortOrder
            }
            if first.code.rawValue != second.code.rawValue {
                return first.code.rawValue < second.code.rawValue
            }
            return first.message < second.message
        }
    }
}
