/// The immutable authoritative rule assignment for one matched tree node.
///
/// A resolution carries only deterministic rule metadata. It does not generate explanations,
/// recommendations, cleanup plans, or other intelligence.
public struct RuleResolution: Equatable, Hashable, Identifiable, Sendable {
    /// The stable identifier of the resolved tree node.
    public let nodeIdentifier: String

    /// The path represented by the resolved tree node.
    public let matchedPath: String

    /// The stable identifier of the rule selected by precedence.
    public let resolvedRuleIdentifier: String

    /// The compiled pattern responsible for the selected match.
    public let originatingPattern: PathPattern

    /// The category declared by the selected rule.
    public let category: RuleCategory

    /// The risk level declared by the selected rule.
    public let riskLevel: RiskLevel

    /// The confidence declared by the selected rule.
    public let confidence: Double

    /// Whether the selected rule declares the matched content safe to delete.
    public let safeToDelete: Bool

    /// The complete immutable metadata of the selected rule.
    public let ruleMetadata: Rule

    /// The node-based stable identity of the resolution.
    public var id: String {
        nodeIdentifier
    }

    let originatingMatch: RuleMatch
    let discardedMatches: [RuleMatch]

    init(
        originatingMatch: RuleMatch,
        compiledRule: CompiledRule,
        confidence: Double,
        riskLevel: RiskLevel,
        safeToDelete: Bool,
        discardedMatches: [RuleMatch]
    ) {
        nodeIdentifier = originatingMatch.nodeIdentifier
        matchedPath = originatingMatch.matchedPath
        resolvedRuleIdentifier = compiledRule.id
        originatingPattern = originatingMatch.matchedPattern
        category = compiledRule.rule.category
        self.riskLevel = riskLevel
        self.confidence = confidence
        self.safeToDelete = safeToDelete
        ruleMetadata = compiledRule.rule
        self.originatingMatch = originatingMatch
        self.discardedMatches = discardedMatches
    }
}
