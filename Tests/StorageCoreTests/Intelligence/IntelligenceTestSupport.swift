import Foundation

@testable import StorageCore

enum IntelligenceFixtures {
    static let resultIdentifier = ModelFixtures.identifier(20)
    static let scanResultIdentifier = ModelFixtures.identifier(21)
    static let generatedAt = Date(timeIntervalSince1970: 1_750_000_000)

    static func engine() -> IntelligenceEngine {
        IntelligenceEngine(
            resultID: resultIdentifier,
            scanResultID: scanResultIdentifier,
            generatedAt: generatedAt
        )
    }

    static func compiledRule(
        id: String,
        application: String,
        owner: String = "Owly Tests",
        category: RuleCategory = .other,
        purpose: String = "Stores application-generated data.",
        explanation: String = "The owning application creates and manages this data.",
        riskLevel: RiskLevel,
        cleanupStrategy: String = "Review the data before removal.",
        confidence: Double = 0.9,
        safeToDelete: Bool,
        pattern: String,
        estimatedRecoverableBytes: UInt64? = nil
    ) throws -> CompiledRule {
        var rule = RuleFixtures.ruleFile(
            id: id,
            application: application,
            owner: owner,
            category: category,
            purpose: purpose,
            explanation: explanation,
            riskLevel: riskLevel,
            cleanupStrategy: cleanupStrategy,
            confidence: confidence,
            safeToDelete: safeToDelete,
            pathPatterns: [pattern]
        ).rule

        if let estimatedRecoverableBytes {
            rule = try addingRecoveryEstimate(
                estimatedRecoverableBytes,
                to: rule
            )
        }

        return try RuleCompiler().compile(rule)
    }

    static func resolve(
        tree: Tree,
        rules: [CompiledRule]
    ) throws -> [RuleResolution] {
        try RuleConflictResolver().resolve(
            matches: RuleResolver().resolve(
                tree: tree,
                rules: rules
            ),
            rules: rules
        )
    }

    static func resolution(
        nodeIdentifier: String,
        matchedPath: String,
        rule: CompiledRule
    ) -> RuleResolution {
        let indexedPattern = rule.patterns[0]
        let match = RuleMatch(
            nodeIdentifier: nodeIdentifier,
            matchedPath: matchedPath,
            ruleIdentifier: rule.id,
            patternIndex: indexedPattern.index,
            matchedPattern: indexedPattern.pattern,
            matchResult: .matched
        )

        return RuleResolution(
            originatingMatch: match,
            compiledRule: rule,
            confidence: rule.rule.confidence,
            riskLevel: rule.rule.riskLevel,
            safeToDelete: rule.rule.safeToDelete,
            discardedMatches: []
        )
    }

    private static func addingRecoveryEstimate(
        _ estimate: UInt64,
        to rule: Rule
    ) throws -> Rule {
        let encoded = try JSONEncoder().encode(rule)
        var object =
            try JSONSerialization.jsonObject(with: encoded) as? [String: Any]
            ?? [:]
        object["estimatedRecoverableBytes"] = estimate
        let updated = try JSONSerialization.data(
            withJSONObject: object,
            options: [.sortedKeys]
        )
        return try JSONDecoder().decode(Rule.self, from: updated)
    }
}
