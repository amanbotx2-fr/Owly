/// Assigns rule confidence using validated declarative metadata only.
///
/// Version one performs no scoring, clamping, filesystem inspection, or heuristic adjustment.
public struct RuleConfidenceEngine: Sendable {
    /// Creates a stateless confidence engine.
    public init() {}

    /// Returns the confidence declared by a compiled rule.
    public func confidence(for rule: CompiledRule) -> Double {
        rule.rule.confidence
    }
}
