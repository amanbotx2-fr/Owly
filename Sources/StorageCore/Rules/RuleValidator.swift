import Foundation

/// Validates decoded rule files without interpreting or matching their path patterns.
public struct RuleValidator: Sendable {
    /// Creates a stateless rule validator.
    public init() {}

    /// Validates one decoded rule file.
    public func validate(_ ruleFile: RuleFile) throws {
        try validate([ruleFile])
    }

    /// Validates decoded rule files and their collection-wide uniqueness constraints.
    public func validate(_ ruleFiles: [RuleFile]) throws {
        var ruleIDs: Set<String> = []
        var pathPatternOwners: [String: String] = [:]

        for ruleFile in ruleFiles {
            try validateFields(in: ruleFile)

            guard ruleIDs.insert(ruleFile.id).inserted else {
                throw RuleError.duplicateRuleID(ruleFile.id)
            }

            for pattern in ruleFile.pathPatterns {
                guard pathPatternOwners[pattern] == nil else {
                    throw RuleError.duplicatePathPattern(
                        pattern: pattern,
                        ruleID: ruleFile.id
                    )
                }
                pathPatternOwners[pattern] = ruleFile.id
            }
        }
    }

    private func validateFields(in ruleFile: RuleFile) throws {
        guard RuleSchema.supports(ruleFile.schemaVersion) else {
            throw RuleError.unsupportedSchemaVersion(
                version: ruleFile.schemaVersion.rawValue,
                ruleID: ruleFile.id
            )
        }

        try validateRequired(ruleFile.id, field: "id", ruleID: ruleFile.id)
        try validateRequired(
            ruleFile.application,
            field: "application",
            ruleID: ruleFile.id
        )
        try validateRequired(ruleFile.owner, field: "owner", ruleID: ruleFile.id)
        try validateRequired(ruleFile.purpose, field: "purpose", ruleID: ruleFile.id)
        try validateRequired(
            ruleFile.explanation,
            field: "explanation",
            ruleID: ruleFile.id
        )
        try validateRequired(
            ruleFile.cleanupStrategy,
            field: "cleanupStrategy",
            ruleID: ruleFile.id
        )

        guard !ruleFile.pathPatterns.isEmpty else {
            throw RuleError.missingPathPatterns(ruleID: ruleFile.id)
        }

        for (index, pattern) in ruleFile.pathPatterns.enumerated() {
            try validateRequired(
                pattern,
                field: "pathPatterns[\(index)]",
                ruleID: ruleFile.id
            )
        }

        for (index, reference) in (ruleFile.references ?? []).enumerated() {
            try validateRequired(
                reference,
                field: "references[\(index)]",
                ruleID: ruleFile.id
            )
        }

        guard ruleFile.confidence.isFinite, (0...1).contains(ruleFile.confidence) else {
            throw RuleError.invalidConfidence(
                ruleID: ruleFile.id,
                value: ruleFile.confidence
            )
        }
    }

    private func validateRequired(
        _ value: String,
        field: String,
        ruleID: String
    ) throws {
        guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw RuleError.emptyRequiredField(field: field, ruleID: ruleID)
        }
    }
}
