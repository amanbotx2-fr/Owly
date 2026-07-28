/// Immutable structured intelligence for one resolved storage node.
public struct IntelligenceAnalysis: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The stable identifier of the analyzed tree node.
    public let nodeIdentifier: String

    /// The matched storage path.
    public let matchedPath: String

    /// The authoritative matched rule and its complete metadata.
    public let matchedRule: Rule

    /// The declared storage ownership.
    public let ownership: StorageOwnership

    /// The category assigned by the authoritative rule.
    public let category: RuleCategory

    /// The deterministic rule-authored explanation.
    public let explanation: IntelligenceExplanation

    /// The rule-authored confidence.
    public let confidence: Double

    /// The rule-authored risk level.
    public let riskLevel: RiskLevel

    /// Whether the rule declares the content safe to delete.
    public let safeToDelete: Bool

    /// The deterministic recoverable-space estimate in bytes.
    public let estimatedRecoverableBytes: UInt64

    /// Structured, nonexecuting recommendations for the node.
    public let recommendations: [IntelligenceRecommendation]

    /// The node-based stable identity of the analysis.
    public var id: String {
        nodeIdentifier
    }
}

/// Converts one final rule resolution and its indexed tree node into structured intelligence.
public struct IntelligenceAnalyzer: Sendable {
    private let recommendationEngine: RecommendationEngine
    private let recoveryEstimator: RecoveryEstimator

    /// Creates an immutable analyzer from deterministic intelligence components.
    public init(
        recommendationEngine: RecommendationEngine = RecommendationEngine(),
        recoveryEstimator: RecoveryEstimator = RecoveryEstimator()
    ) {
        self.recommendationEngine = recommendationEngine
        self.recoveryEstimator = recoveryEstimator
    }

    /// Analyzes one tree node using its authoritative rule resolution.
    ///
    /// - Throws: ``IntelligenceError`` when the resolution does not describe the supplied node.
    public func analyze(
        node: ScanNode,
        resolution: RuleResolution
    ) throws -> IntelligenceAnalysis {
        guard
            node.id == resolution.nodeIdentifier,
            node.path == resolution.matchedPath
        else {
            throw IntelligenceError.inconsistentResolutionPath(
                nodeIdentifier: resolution.nodeIdentifier,
                expectedPath: node.path,
                actualPath: resolution.matchedPath
            )
        }

        let estimatedRecoverableBytes = recoveryEstimator.estimate(
            for: node,
            resolution: resolution
        )

        return IntelligenceAnalysis(
            nodeIdentifier: node.id,
            matchedPath: node.path,
            matchedRule: resolution.ruleMetadata,
            ownership: StorageOwnership(resolution: resolution),
            category: resolution.category,
            explanation: IntelligenceExplanation(resolution: resolution),
            confidence: resolution.confidence,
            riskLevel: resolution.riskLevel,
            safeToDelete: resolution.safeToDelete,
            estimatedRecoverableBytes: estimatedRecoverableBytes,
            recommendations: recommendationEngine.recommendations(
                for: resolution,
                estimatedRecoverableBytes: estimatedRecoverableBytes
            )
        )
    }
}
