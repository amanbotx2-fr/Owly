import StorageCore

/// Versioned machine-readable output produced by `owly search`.
public struct SearchCommandOutput: Codable, Equatable, Hashable, Sendable {
    /// The current Search-output schema version.
    public static let currentSchemaVersion = 1

    /// The schema version used by this payload.
    public let schemaVersion: Int

    /// The stable command discriminator.
    public let command: String

    /// The standardized root represented by the analyzed hierarchy.
    public let rootPath: String

    /// The trimmed query used for case-insensitive matching.
    public let query: String

    /// Every metadata filter applied with AND semantics.
    public let filters: SearchFiltersOutput

    /// The number of matching results.
    public let totalResults: UInt64

    /// Matching nodes in deterministic relevance and path order.
    public let results: [SearchResultOutput]

    /// Creates a stable version-one Search payload.
    public init(
        rootPath: String,
        query: String,
        filters: SearchFiltersOutput,
        results: [SearchResultOutput]
    ) {
        schemaVersion = Self.currentSchemaVersion
        command = "search"
        self.rootPath = rootPath
        self.query = query
        self.filters = filters
        totalResults = UInt64(results.count)
        self.results = results
    }
}

/// Metadata filters applied to one Search operation.
public struct SearchFiltersOutput: Codable, Equatable, Hashable, Sendable {
    /// Required risk metadata, when selected.
    public let risk: RiskLevel?

    /// Required recommendation group, when selected.
    public let recommendation: SearchRecommendationKind?

    /// Required case-insensitive owner substring, when selected.
    public let owner: String?

    /// Required storage category, when selected.
    public let category: RuleCategory?

    /// Creates immutable Search-filter output.
    public init(
        risk: RiskLevel? = nil,
        recommendation: SearchRecommendationKind? = nil,
        owner: String? = nil,
        category: RuleCategory? = nil
    ) {
        self.risk = risk
        self.recommendation = recommendation
        self.owner = owner
        self.category = category
    }
}

/// One matching node and its existing classification metadata.
public struct SearchResultOutput: Codable, Equatable, Hashable, Sendable {
    /// The full immutable node path.
    public let path: String

    /// The final file or directory name.
    public let name: String

    /// Whether the matching scan node is a file or folder.
    public let nodeKind: ScanNode.Content.Kind

    /// The relevance band that placed this result.
    public let relevance: SearchMatchRelevance

    /// The application name from existing intelligence, when known.
    public let application: String?

    /// The existing storage category, when known.
    public let category: RuleCategory?

    /// The existing declared owner, when known.
    public let ownership: String?

    /// Existing structured recommendations in their original order.
    public let recommendations: [SearchRecommendationKind]

    /// Existing declared risk, when known.
    public let risk: RiskLevel?

    /// Existing deterministic recoverable bytes, including a valid zero value.
    public let recoverableBytes: UInt64?

    /// Existing deterministic explanation, when known.
    public let explanation: String?

    /// Existing rule-authored confidence, when known.
    public let confidence: Double?

    /// Existing rule-authored deletion-safety declaration, when known.
    public let deletionSafety: SearchDeletionSafety?

    /// Creates immutable Search-result output.
    public init(
        path: String,
        name: String,
        nodeKind: ScanNode.Content.Kind,
        relevance: SearchMatchRelevance,
        application: String?,
        category: RuleCategory?,
        ownership: String?,
        recommendations: [SearchRecommendationKind],
        risk: RiskLevel?,
        recoverableBytes: UInt64?,
        explanation: String?,
        confidence: Double?,
        deletionSafety: SearchDeletionSafety?
    ) {
        self.path = path
        self.name = name
        self.nodeKind = nodeKind
        self.relevance = relevance
        self.application = application
        self.category = category
        self.ownership = ownership
        self.recommendations = recommendations
        self.risk = risk
        self.recoverableBytes = recoverableBytes
        self.explanation = explanation
        self.confidence = confidence
        self.deletionSafety = deletionSafety
    }
}

/// Deterministic Search relevance bands in descending priority.
public enum SearchMatchRelevance: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// The query equals the complete node name.
    case exactName = "exact-name"

    /// A searchable field begins with the query.
    case prefix

    /// A searchable field contains the query.
    case substring

    var rank: Int {
        switch self {
        case .exactName:
            0
        case .prefix:
            1
        case .substring:
            2
        }
    }
}

// swift-format-ignore
/// Presentation groups for existing structured recommendations.
public enum SearchRecommendationKind: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Retain the content.
    case keep

    /// The authoritative metadata declares the content safe to clean.
    case safeToClean = "safe-to-clean"

    /// Review or manually verify the content.
    case requiresReview = "requires-review"

    /// The content is managed by a system component.
    case systemManaged = "system-managed"

    /// A concise display label for terminal presentation.
    public var title: String {
        switch self {
        case .keep:
            "Keep"
        case .safeToClean:
            "Safe to clean"
        case .requiresReview:
            "Requires review"
        case .systemManaged:
            "System managed"
        }
    }
}

/// Deletion-safety declarations shown for classified Search results.
public enum SearchDeletionSafety: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// The authoritative rule explicitly declares the node safe to delete.
    case safeToDelete = "safe-to-delete"

    /// The authoritative rule does not declare the node safe to delete.
    case notDeclaredSafe = "not-declared-safe"
}
