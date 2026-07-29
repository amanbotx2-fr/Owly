import StorageCore

/// Versioned machine-readable output produced by `owly explain`.
public struct ExplainCommandOutput: Codable, Equatable, Hashable, Sendable {
    /// The current Explain-output schema version.
    public static let currentSchemaVersion = 1

    /// The schema version used by this payload.
    public let schemaVersion: Int

    /// The stable command discriminator.
    public let command: String

    /// The standardized requested path represented by this explanation.
    public let path: String

    /// Whether deterministic intelligence exists for the requested path.
    public let status: ExplainStatus

    /// Rule-backed classification data, or `nil` when the path is unknown.
    public let classification: ExplainClassificationOutput?

    /// A deterministic human-readable explanation and its provenance.
    public let explanation: ExplainExplanationOutput

    /// Rule-authored confidence, or `nil` when the path is unknown.
    public let confidence: ExplainConfidenceOutput?

    /// Rule-authored risk, or `nil` when the path is unknown.
    public let risk: RiskLevel?

    /// Structured recommendations for the requested path only.
    public let recommendations: [ExplainRecommendationOutput]

    /// Deterministic recovery information for the requested path.
    public let recoverableStorage: ExplainRecoverableStorageOutput

    /// Public rule provenance, or `nil` when the path is unknown.
    public let matchedRule: ExplainMatchedRuleOutput?

    /// Why no deterministic classification exists, or `nil` for a classified path.
    public let unknownReason: String?

    /// Creates a stable version-one Explain payload.
    public init(
        path: String,
        status: ExplainStatus,
        classification: ExplainClassificationOutput?,
        explanation: ExplainExplanationOutput,
        confidence: ExplainConfidenceOutput?,
        risk: RiskLevel?,
        recommendations: [ExplainRecommendationOutput],
        recoverableStorage: ExplainRecoverableStorageOutput,
        matchedRule: ExplainMatchedRuleOutput?,
        unknownReason: String?
    ) {
        schemaVersion = Self.currentSchemaVersion
        command = "explain"
        self.path = path
        self.status = status
        self.classification = classification
        self.explanation = explanation
        self.confidence = confidence
        self.risk = risk
        self.recommendations = recommendations
        self.recoverableStorage = recoverableStorage
        self.matchedRule = matchedRule
        self.unknownReason = unknownReason
    }
}

/// Classification states supported by Explain version one.
public enum ExplainStatus: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Existing rule-backed intelligence classified the requested path.
    case classified

    /// No matching rule produced intelligence for the requested path.
    case unknown
}

/// Public classification fields for one understood path.
public struct ExplainClassificationOutput: Codable, Equatable, Hashable, Sendable {
    /// The application or technology declared by the authoritative rule.
    public let application: String

    /// The storage category declared by the authoritative rule.
    public let category: RuleCategory

    /// The owner declared by the authoritative rule.
    public let ownership: String

    /// Whether rule metadata authorizes deletion.
    public let deletionSafety: ExplainDeletionSafety

    /// Creates immutable classification output.
    public init(
        application: String,
        category: RuleCategory,
        ownership: String,
        deletionSafety: ExplainDeletionSafety
    ) {
        self.application = application
        self.category = category
        self.ownership = ownership
        self.deletionSafety = deletionSafety
    }
}

/// Deletion-safety declarations shown by Explain.
public enum ExplainDeletionSafety: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// The authoritative rule explicitly declares the path safe to delete.
    case safeToDelete = "safe-to-delete"

    /// The authoritative rule does not declare the path safe to delete.
    case notDeclaredSafe = "not-declared-safe"
}

/// Deterministic explanation text and its public provenance.
public struct ExplainExplanationOutput: Codable, Equatable, Hashable, Sendable {
    /// The concise explanation presented to users.
    public let summary: String

    /// The rule-authored purpose, or `nil` for an unknown path.
    public let purpose: String?

    /// The rule-authored cleanup strategy, when one exists.
    public let cleanupStrategy: String?

    /// The stable source category for the explanation.
    public let source: ExplainExplanationSource

    /// Creates immutable explanation output.
    public init(
        summary: String,
        purpose: String?,
        cleanupStrategy: String?,
        source: ExplainExplanationSource
    ) {
        self.summary = summary
        self.purpose = purpose
        self.cleanupStrategy = cleanupStrategy
        self.source = source
    }
}

// swift-format-ignore
/// Provenance categories for deterministic Explain text.
public enum ExplainExplanationSource: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// The text was copied from authoritative rule metadata.
    case ruleMetadata = "rule-metadata"

    /// The text describes the absence of an authoritative classification.
    case classificationStatus = "classification-status"
}

/// Rule-authored confidence and its deterministic display band.
public struct ExplainConfidenceOutput: Codable, Equatable, Hashable, Sendable {
    /// The original confidence value from zero through one.
    public let value: Double

    /// The deterministic confidence band.
    public let level: ExplainConfidenceLevel

    /// Creates immutable confidence output.
    public init(value: Double, level: ExplainConfidenceLevel) {
        self.value = value
        self.level = level
    }
}

// swift-format-ignore
/// Fixed confidence bands shared by Explain version one.
public enum ExplainConfidenceLevel: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Confidence at or above 0.9.
    case high

    /// Confidence from 0.75 up to, but not including, 0.9.
    case medium

    /// Confidence below 0.75.
    case low
}

/// A presentation-safe recommendation for one explained path.
public struct ExplainRecommendationOutput: Codable, Equatable, Hashable, Sendable {
    /// The stable recommendation outcome.
    public let kind: ExplainRecommendationKind

    /// A concise display label.
    public let title: String

    /// Creates immutable recommendation output.
    public init(kind: ExplainRecommendationKind, title: String) {
        self.kind = kind
        self.title = title
    }
}

// swift-format-ignore
/// Recommendation outcomes supported by Explain version one.
public enum ExplainRecommendationKind: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Retain the content.
    case keep

    /// The rule declares the content safe to clean.
    case safeToClean = "safe-to-clean"

    /// Review or manually verify the content.
    case requiresReview = "requires-review"

    /// The content is managed by a system component.
    case systemManaged = "system-managed"
}

/// Recoverable-space availability and value for one explained path.
public struct ExplainRecoverableStorageOutput: Codable, Equatable, Hashable, Sendable {
    /// Whether a deterministic recovery estimate is available.
    public let availability: ExplainRecoverableStorageAvailability

    /// Recoverable logical bytes, or `nil` when classification is unavailable.
    public let bytes: UInt64?

    /// Creates immutable recovery output.
    public init(
        availability: ExplainRecoverableStorageAvailability,
        bytes: UInt64?
    ) {
        self.availability = availability
        self.bytes = bytes
    }
}

// swift-format-ignore
/// Recovery-estimate states supported by Explain version one.
public enum ExplainRecoverableStorageAvailability: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// A deterministic estimate is present, including a valid zero-byte estimate.
    case available

    /// No rule-backed estimate can be produced.
    case unavailable
}

/// Public provenance for the authoritative rule behind a classification.
public struct ExplainMatchedRuleOutput: Codable, Equatable, Hashable, Sendable {
    /// The stable declarative rule identifier.
    public let identifier: String

    /// The type of source that supplied the rule metadata.
    public let source: ExplainRuleSource

    /// The matching strategy, when exposed by the analysis façade.
    public let matchType: String?

    /// Creates immutable matched-rule output.
    public init(
        identifier: String,
        source: ExplainRuleSource,
        matchType: String?
    ) {
        self.identifier = identifier
        self.source = source
        self.matchType = matchType
    }
}

/// Public source categories for matched rules.
public enum ExplainRuleSource: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// A validated declarative Owly rule supplied the metadata.
    case declarativeRule = "declarative-rule"
}
