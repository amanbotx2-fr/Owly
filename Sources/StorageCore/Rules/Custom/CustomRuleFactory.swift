struct CustomRuleFactory {
    func make(
        identifier: String,
        base: Rule?,
        document: ValidatedCustomRuleDocument,
        source: RuleSource,
        sourceIdentifier: String? = nil
    ) -> Rule {
        let fields = document.parsed.document
        let profile = recommendationProfile(document.recommendation)
        let text = resolvedText(identifier: identifier, base: base, fields: fields)

        return Rule(
            id: identifier,
            schemaVersion: fields.schemaVersion.map(RuleVersion.init(rawValue:))
                ?? base?.schemaVersion
                ?? RuleSchema.currentVersion,
            application: fields.application ?? base?.application ?? text.displayName,
            owner: fields.owner ?? base?.owner ?? "Custom Rule",
            category: document.category ?? base?.category ?? .other,
            purpose: fields.purpose ?? base?.purpose ?? text.description,
            explanation: text.explanation,
            riskLevel: document.riskLevel ?? profile?.risk ?? base?.riskLevel ?? .review,
            cleanupStrategy: fields.cleanupStrategy
                ?? profile?.cleanupStrategy
                ?? base?.cleanupStrategy
                ?? "Review this storage before making changes.",
            confidence: document.confidence ?? base?.confidence ?? 0.9,
            safeToDelete: fields.safeToDelete
                ?? profile?.safeToDelete
                ?? base?.safeToDelete
                ?? false,
            pathPatterns: document.patterns ?? base?.pathPatterns ?? [],
            references: fields.references ?? base?.references,
            displayName: text.displayName,
            version: fields.version ?? base?.version ?? "1.0.0",
            author: fields.author ?? base?.author ?? "Owly user",
            supportedMacOSVersions: fields.supportedMacOSVersions
                ?? base?.supportedMacOSVersions
                ?? .all,
            description: text.description,
            priority: fields.priority ?? base?.priority ?? RuleSchema.version1Priority,
            source: source,
            sourceIdentifier: sourceIdentifier,
            estimatedRecoverableBytes: base?.estimatedRecoverableBytes
        )
    }

    private func resolvedText(
        identifier: String,
        base: Rule?,
        fields: CustomRuleDocument
    ) -> CustomRuleText {
        let explanation =
            fields.explanation
            ?? fields.reason
            ?? base?.explanation
            ?? "User-defined storage rule."
        let description =
            fields.description
            ?? fields.reason
            ?? base?.description
            ?? explanation
        let displayName =
            fields.displayName
            ?? base?.displayName
            ?? fields.application
            ?? identifier
        return CustomRuleText(
            displayName: displayName,
            explanation: explanation,
            description: description
        )
    }

    private func recommendationProfile(_ value: String?) -> CustomRecommendationProfile? {
        switch value {
        case "safe":
            CustomRecommendationProfile(
                risk: .safe,
                safeToDelete: true,
                cleanupStrategy: "Remove the matched storage; it can be regenerated."
            )
        case "review":
            CustomRecommendationProfile(
                risk: .review,
                safeToDelete: false,
                cleanupStrategy: "Review the matched storage before removal."
            )
        case "keep":
            CustomRecommendationProfile(
                risk: .critical,
                safeToDelete: false,
                cleanupStrategy: "Keep the matched storage."
            )
        default:
            nil
        }
    }
}

private struct CustomRuleText {
    let displayName: String
    let explanation: String
    let description: String
}

private struct CustomRecommendationProfile {
    let risk: RiskLevel
    let safeToDelete: Bool
    let cleanupStrategy: String
}
