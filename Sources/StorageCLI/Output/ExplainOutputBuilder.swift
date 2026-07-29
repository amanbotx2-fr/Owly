import StorageCore

/// Converts one existing StorageAnalysis into a root-only Explain response.
struct ExplainOutputBuilder: Sendable {
    private static let unknownReason = "No matching rule was found for the requested path."

    func build(from analysis: StorageAnalysis) -> ExplainCommandOutput {
        let root = analysis.scanResult.root
        guard
            let rootAnalysis = analysis.intelligenceResult.analyses.first(where: {
                $0.nodeIdentifier == root.id && $0.matchedPath == root.path
            })
        else {
            return unknownOutput(path: root.path)
        }

        return ExplainCommandOutput(
            path: root.path,
            status: .classified,
            classification: ExplainClassificationOutput(
                application: rootAnalysis.ownership.application,
                category: rootAnalysis.category,
                ownership: rootAnalysis.ownership.owner,
                deletionSafety: rootAnalysis.safeToDelete
                    ? .safeToDelete
                    : .notDeclaredSafe
            ),
            explanation: ExplainExplanationOutput(
                summary: rootAnalysis.explanation.summary,
                purpose: rootAnalysis.explanation.purpose,
                cleanupStrategy: rootAnalysis.explanation.cleanupStrategy,
                source: .ruleMetadata
            ),
            confidence: ExplainConfidenceOutput(
                value: rootAnalysis.confidence,
                level: confidenceLevel(for: rootAnalysis.confidence)
            ),
            risk: rootAnalysis.riskLevel,
            recommendations: rootAnalysis.recommendations.map(recommendation),
            recoverableStorage: ExplainRecoverableStorageOutput(
                availability: .available,
                bytes: rootAnalysis.estimatedRecoverableBytes
            ),
            matchedRule: ExplainMatchedRuleOutput(
                identifier: rootAnalysis.matchedRule.id,
                source: .declarativeRule,
                matchType: nil
            ),
            unknownReason: nil
        )
    }

    private func unknownOutput(path: String) -> ExplainCommandOutput {
        ExplainCommandOutput(
            path: path,
            status: .unknown,
            classification: nil,
            explanation: ExplainExplanationOutput(
                summary: Self.unknownReason,
                purpose: nil,
                cleanupStrategy: nil,
                source: .classificationStatus
            ),
            confidence: nil,
            risk: nil,
            recommendations: [],
            recoverableStorage: ExplainRecoverableStorageOutput(
                availability: .unavailable,
                bytes: nil
            ),
            matchedRule: nil,
            unknownReason: Self.unknownReason
        )
    }

    private func confidenceLevel(for confidence: Double) -> ExplainConfidenceLevel {
        if confidence < 0.75 {
            return .low
        }
        if confidence < 0.9 {
            return .medium
        }
        return .high
    }

    private func recommendation(
        _ recommendation: IntelligenceRecommendation
    ) -> ExplainRecommendationOutput {
        let kind: ExplainRecommendationKind

        switch recommendation.kind {
        case .keep:
            kind = .keep
        case .review, .requiresManualVerification:
            kind = .requiresReview
        case .safeToClean:
            kind = .safeToClean
        case .systemManaged:
            kind = .systemManaged
        }

        return ExplainRecommendationOutput(
            kind: kind,
            title: title(for: kind)
        )
    }

    private func title(for kind: ExplainRecommendationKind) -> String {
        switch kind {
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
