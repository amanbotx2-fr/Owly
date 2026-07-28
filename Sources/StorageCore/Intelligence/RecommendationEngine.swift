import Foundation

/// A structured, nonexecuting recommendation for an understood storage node.
public struct IntelligenceRecommendation: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// Recommendation outcomes supported by the deterministic version-one policy.
    public enum Kind: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
        /// The content should be retained.
        case keep

        /// The content should be reviewed by the user.
        case review

        /// The rule declares the content safe to clean.
        case safeToClean = "safe-to-clean"

        /// The metadata does not authorize deterministic cleanup.
        case requiresManualVerification = "requires-manual-verification"

        /// The content is managed by a system component.
        case systemManaged = "system-managed"

        /// A concise display label for the structured outcome.
        public var title: String {
            switch self {
            case .keep:
                "Keep"
            case .review:
                "Review"
            case .safeToClean:
                "Safe to clean"
            case .requiresManualVerification:
                "Requires manual verification"
            case .systemManaged:
                "System managed"
            }
        }
    }

    /// A deterministic identifier derived from the node, rule, and recommendation kind.
    public let id: UUID

    /// The structured recommendation outcome.
    public let kind: Kind

    /// The identifier of the storage node.
    public let nodeIdentifier: String

    /// The matched storage path.
    public let path: String

    /// The identifier of the authoritative rule.
    public let ruleIdentifier: String

    /// Rule-authored details supporting the recommendation.
    public let details: String

    /// Rule-authored removal or cleanup information.
    public let removalImpact: String

    /// The declared risk level.
    public let riskLevel: RiskLevel

    /// Whether the selected rule declares the content safe to delete.
    public let safeToDelete: Bool

    /// The deterministic recoverable-space estimate.
    public let estimatedRecoverableBytes: UInt64
}

/// Generates structured recommendations from final rule metadata.
///
/// The engine never executes cleanup. Its policy uses only category, risk, and deletion-safety
/// declarations already carried by a ``RuleResolution``.
public struct RecommendationEngine: Sendable {
    /// Creates a stateless recommendation engine.
    public init() {}

    /// Returns one structured recommendation for an understood storage node.
    public func recommendations(
        for resolution: RuleResolution,
        estimatedRecoverableBytes: UInt64
    ) -> [IntelligenceRecommendation] {
        let kind = recommendationKind(for: resolution)
        let rule = resolution.ruleMetadata
        let identifierSource = [
            resolution.nodeIdentifier,
            resolution.resolvedRuleIdentifier,
            kind.rawValue,
        ].joined(separator: "\u{0}")

        return [
            IntelligenceRecommendation(
                id: stableIdentifier(for: identifierSource),
                kind: kind,
                nodeIdentifier: resolution.nodeIdentifier,
                path: resolution.matchedPath,
                ruleIdentifier: resolution.resolvedRuleIdentifier,
                details: rule.explanation,
                removalImpact: rule.cleanupStrategy ?? rule.explanation,
                riskLevel: resolution.riskLevel,
                safeToDelete: resolution.safeToDelete,
                estimatedRecoverableBytes: estimatedRecoverableBytes
            )
        ]
    }

    private func recommendationKind(
        for resolution: RuleResolution
    ) -> IntelligenceRecommendation.Kind {
        if resolution.category == .system {
            return .systemManaged
        }
        if resolution.riskLevel == .critical {
            return .keep
        }
        if resolution.riskLevel == .review {
            return .review
        }
        if resolution.safeToDelete {
            return .safeToClean
        }
        return .requiresManualVerification
    }

    private func stableIdentifier(for value: String) -> UUID {
        var high: UInt64 = 14_695_981_039_346_656_037
        var low: UInt64 = 7_809_847_782_469_553_757

        for byte in value.utf8 {
            high ^= UInt64(byte)
            high &*= 1_099_511_628_211
            low ^= UInt64(byte)
            low &*= 14_029_467_366_897_019_727
        }

        return UUID(
            uuid: (
                UInt8(truncatingIfNeeded: high >> 56),
                UInt8(truncatingIfNeeded: high >> 48),
                UInt8(truncatingIfNeeded: high >> 40),
                UInt8(truncatingIfNeeded: high >> 32),
                UInt8(truncatingIfNeeded: high >> 24),
                UInt8(truncatingIfNeeded: high >> 16),
                UInt8(truncatingIfNeeded: high >> 8),
                UInt8(truncatingIfNeeded: high),
                UInt8(truncatingIfNeeded: low >> 56),
                UInt8(truncatingIfNeeded: low >> 48),
                UInt8(truncatingIfNeeded: low >> 40),
                UInt8(truncatingIfNeeded: low >> 32),
                UInt8(truncatingIfNeeded: low >> 24),
                UInt8(truncatingIfNeeded: low >> 16),
                UInt8(truncatingIfNeeded: low >> 8),
                UInt8(truncatingIfNeeded: low)
            )
        )
    }
}
