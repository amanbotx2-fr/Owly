/// Estimates recoverable storage from immutable node size and resolved rule declarations.
///
/// Version one returns zero for content not declared safe to delete. Safe content uses its logical
/// node size, capped by a rule-authored recovery estimate when one is present.
public struct RecoveryEstimator: Sendable {
    /// Creates a stateless recovery estimator.
    public init() {}

    /// Returns the deterministic recoverable-space estimate in bytes.
    public func estimate(
        for node: ScanNode,
        resolution: RuleResolution
    ) -> UInt64 {
        guard resolution.safeToDelete else {
            return 0
        }

        let logicalSize =
            switch node.content {
            case .file(let metadata):
                metadata.sizeInBytes
            case .folder(let metadata):
                metadata.sizeInBytes
            }

        guard let declaredEstimate = resolution.ruleMetadata.estimatedRecoverableBytes else {
            return logicalSize
        }
        return min(logicalSize, declaredEstimate)
    }
}
