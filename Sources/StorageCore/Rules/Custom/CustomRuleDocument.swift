import Foundation

struct CustomRuleDocument: Decodable {
    struct Match: Decodable {
        let path: String?
        let paths: [String]?
    }

    let schemaVersion: Int?
    let id: String?
    let extends: String?
    let disable: String?
    let match: Match?
    let pathPatterns: [String]?
    let recommendation: String?
    let confidence: Double?
    let reason: String?
    let displayName: String?
    let application: String?
    let owner: String?
    let category: String?
    let purpose: String?
    let explanation: String?
    let risk: String?
    let riskLevel: String?
    let cleanupStrategy: String?
    let safeToDelete: Bool?
    let references: [String]?
    let version: String?
    let author: String?
    let supportedMacOSVersions: SupportedMacOSVersions?
    let description: String?
    let priority: Int?

    var declaredPatterns: [String]? {
        if let pathPatterns {
            return pathPatterns
        }
        guard let match else {
            return nil
        }
        if let path = match.path {
            return [path]
        }
        return match.paths
    }

    var targetIdentifier: String? {
        disable ?? id ?? `extends`
    }

    var explicitOverrideFields: [String] {
        let fields: [(String, Bool)] = [
            ("pathPatterns", declaredPatterns != nil),
            ("recommendation", recommendation != nil),
            ("confidence", confidence != nil),
            ("reason", reason != nil),
            ("displayName", displayName != nil),
            ("application", application != nil),
            ("owner", owner != nil),
            ("category", category != nil),
            ("purpose", purpose != nil),
            ("explanation", explanation != nil),
            ("risk", risk != nil || riskLevel != nil),
            ("cleanupStrategy", cleanupStrategy != nil),
            ("safeToDelete", safeToDelete != nil),
            ("references", references != nil),
            ("version", version != nil),
            ("author", author != nil),
            ("supportedMacOSVersions", supportedMacOSVersions != nil),
            ("description", description != nil),
            ("priority", priority != nil),
        ]
        return fields.compactMap { $0.1 ? $0.0 : nil }
    }
}

struct UnsupportedCustomRuleField {
    let name: String
    let line: Int?
}

struct ParsedCustomRuleDocument {
    let document: CustomRuleDocument
    let fileURL: URL
    let linesByField: [String: Int]
    let unsupportedFields: [UnsupportedCustomRuleField]

    var filePath: String {
        fileURL.standardizedFileURL.path
    }

    func line(for field: String) -> Int? {
        if field == "pathPatterns" {
            return linesByField["match.path"]
                ?? linesByField["match.paths"]
                ?? linesByField["match"]
                ?? linesByField[field]
        }
        if field == "risk" {
            return linesByField["risk"] ?? linesByField["riskLevel"]
        }
        return linesByField[field]
    }
}

enum CustomRuleOperation {
    case add
    case inherited(parentIdentifier: String)
    case override(parentIdentifier: String)
    case disable(identifier: String)
}

struct ValidatedCustomRuleDocument {
    let parsed: ParsedCustomRuleDocument
    let operation: CustomRuleOperation
    let recommendation: String?
    let confidence: Double?
    let category: RuleCategory?
    let riskLevel: RiskLevel?
    let patterns: [String]?
}
