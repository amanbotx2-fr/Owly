import Foundation
import StorageCore

/// Version policy for declarative rule fixture documents.
enum RuleFixtureSchema {
    static let currentVersion = 1
    static let supportedVersions: Set<Int> = [currentVersion]
}

/// Minimal envelope decoded before any version-specific fixture fields.
struct RuleFixtureDocumentHeader: Decodable, Sendable {
    let schemaVersion: Int
}

/// One versioned fixture document containing declaration-ordered cases.
struct RuleFixtureDocument: Decodable, Sendable {
    let schemaVersion: Int
    let fixtures: [RuleFixture]
}

/// One synthetic candidate path and its expected production behavior.
struct RuleFixture: Decodable, Sendable {
    let name: String?
    let path: String
    let metadata: RuleFixtureMetadata?
    let expect: RuleFixtureExpectation
    let skip: String?
    let notes: String?
}

/// Optional synthetic node metadata used by production intelligence components.
struct RuleFixtureMetadata: Decodable, Sendable {
    enum Kind: String, Decodable, Sendable {
        case file
        case folder
    }

    let kind: Kind?
    let logicalSizeBytes: UInt64?
    let fileCount: UInt64?
    let folderCount: UInt64?
    let hidden: Bool?
    let symbolicLink: Bool?
}

/// Expected resolution, recommendation, provenance, and explanation values.
struct RuleFixtureExpectation: Decodable, Sendable {
    let matches: Bool
    let winningRule: String?
    let patternKind: PathPatternKind?
    let category: RuleCategory?
    let recommendation: IntelligenceRecommendation.Kind?
    let risk: RiskLevel?
    let confidence: Double?
    let provenance: RuleFixtureProvenanceExpectation?
    let explanation: RuleFixtureExplanationExpectation?
}

/// Expected rule-registry origin for a winning match.
struct RuleFixtureProvenanceExpectation: Decodable, Sendable {
    let source: RuleSource
    let identifier: String?
}

/// Optional exact checks against Owly's production explanation projection.
struct RuleFixtureExplanationExpectation: Decodable, Sendable {
    let reason: String?
    let rationale: String?
    let purpose: String?
}
