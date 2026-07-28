/// Assigns risk and deletion-safety values using validated declarative metadata only.
///
/// Version one does not infer risk from paths, categories, confidence, or filesystem state.
public struct RuleRiskEngine: Sendable {
    /// Creates a stateless risk engine.
    public init() {}

    /// Returns the risk level declared by a compiled rule.
    public func riskLevel(for rule: CompiledRule) -> RiskLevel {
        rule.rule.riskLevel
    }

    /// Returns the deletion-safety declaration carried by a compiled rule.
    public func safeToDelete(for rule: CompiledRule) -> Bool {
        rule.rule.safeToDelete
    }
}
