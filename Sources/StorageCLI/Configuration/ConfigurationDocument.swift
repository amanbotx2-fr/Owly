import Foundation

enum ConfigurationScalar: Equatable, Hashable, Sendable {
    case string(String)
    case boolean(Bool)
    case integer(Int)
    case unsupported(String)

    var displayValue: String {
        switch self {
        case .string(let value): value
        case .boolean(let value): value ? "true" : "false"
        case .integer(let value): String(value)
        case .unsupported(let type): "<\(type)>"
        }
    }
}

/// Immutable flattened representation of one configuration file.
struct ConfigurationDocument: Equatable, Sendable {
    let values: [String: ConfigurationScalar]
    let linesByKey: [String: Int]
    let declaredSections: Set<String>

    init(
        values: [String: ConfigurationScalar] = [:],
        linesByKey: [String: Int] = [:],
        declaredSections: Set<String> = []
    ) {
        self.values = values
        self.linesByKey = linesByKey
        self.declaredSections = declaredSections
    }

    func setting(_ value: ConfigurationScalar, for key: String) -> ConfigurationDocument {
        var updated = values
        updated[key] = value
        return ConfigurationDocument(
            values: updated,
            linesByKey: linesByKey,
            declaredSections: declaredSections
        )
    }

    func unsetting(_ key: String) -> ConfigurationDocument {
        var updated = values
        updated.removeValue(forKey: key)
        return ConfigurationDocument(
            values: updated,
            linesByKey: linesByKey,
            declaredSections: declaredSections
        )
    }
}
