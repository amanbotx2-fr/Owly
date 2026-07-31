import Foundation

struct CustomRuleValidator: Sendable {
    private let valueValidator = CustomRuleValueValidator()

    func validate(
        _ parsed: ParsedCustomRuleDocument
    ) -> Result<ValidatedCustomRuleDocument, CustomRuleDiagnostic> {
        do {
            return .success(try validated(parsed))
        } catch let failure as CustomRuleValidationFailure {
            return .failure(
                CustomRuleDiagnostic(
                    code: failure.code,
                    file: parsed.filePath,
                    ruleIdentifier: parsed.document.targetIdentifier,
                    reason: failure.reason,
                    line: failure.field.flatMap(parsed.line(for:))
                )
            )
        } catch {
            return .failure(
                CustomRuleDiagnostic(
                    code: .malformedDocument,
                    file: parsed.filePath,
                    ruleIdentifier: parsed.document.targetIdentifier,
                    reason: "The custom rule could not be validated."
                )
            )
        }
    }

    private func validated(
        _ parsed: ParsedCustomRuleDocument
    ) throws -> ValidatedCustomRuleDocument {
        if let unsupportedField = parsed.unsupportedFields.first {
            throw valueValidator.failure(
                .unsupportedField,
                "Field '\(unsupportedField.name)' is not supported by the custom-rule schema.",
                field: unsupportedField.name
            )
        }
        let document = parsed.document
        try valueValidator.validateSchemaVersion(document.schemaVersion)
        try valueValidator.validateOptionalText(in: document)
        try valueValidator.validatePriority(document.priority)

        let operation = try operation(for: document)
        let recommendation = try valueValidator.recommendation(document.recommendation)
        let confidence = try valueValidator.confidence(document.confidence)
        let category = try valueValidator.category(document.category)
        let risk = try valueValidator.risk(document.riskLevel ?? document.risk)
        let patterns = try valueValidator.patterns(document.declaredPatterns)
        try validateRequirements(
            operation: operation,
            document: document,
            recommendation: recommendation,
            patterns: patterns
        )

        return ValidatedCustomRuleDocument(
            parsed: parsed,
            operation: operation,
            recommendation: recommendation,
            confidence: confidence,
            category: category,
            riskLevel: risk,
            patterns: patterns
        )
    }

    private func validateRequirements(
        operation: CustomRuleOperation,
        document: CustomRuleDocument,
        recommendation: String?,
        patterns: [String]?
    ) throws {
        switch operation {
        case .add:
            guard let patterns, !patterns.isEmpty else {
                throw valueValidator.failure(
                    .missingRequiredField,
                    "A new custom rule must define 'match.path', 'match.paths', or 'pathPatterns'.",
                    field: "match"
                )
            }
            guard recommendation != nil else {
                throw valueValidator.failure(
                    .missingRequiredField,
                    "A new custom rule must define 'recommendation'.",
                    field: "recommendation"
                )
            }
        case .inherited, .override:
            break
        case .disable:
            try validateDisable(document)
        }
    }

    private func validateDisable(_ document: CustomRuleDocument) throws {
        guard document.id == nil, document.extends == nil else {
            throw valueValidator.failure(
                .invalidOperation,
                "A disable document cannot also add or extend a rule.",
                field: "disable"
            )
        }
        guard !hasRuleFieldsBeyondDisable(document) else {
            throw valueValidator.failure(
                .invalidOperation,
                "A disable document may contain only 'disable' and 'schemaVersion'.",
                field: "disable"
            )
        }
    }

    private func hasRuleFieldsBeyondDisable(_ document: CustomRuleDocument) -> Bool {
        document.declaredPatterns != nil
            || document.recommendation != nil
            || document.confidence != nil
            || document.reason != nil
            || document.displayName != nil
            || document.application != nil
            || document.owner != nil
            || document.category != nil
            || document.purpose != nil
            || document.explanation != nil
            || document.risk != nil
            || document.riskLevel != nil
            || document.cleanupStrategy != nil
            || document.safeToDelete != nil
            || document.references != nil
            || document.version != nil
            || document.author != nil
            || document.supportedMacOSVersions != nil
            || document.description != nil
            || document.priority != nil
    }

    private func operation(for document: CustomRuleDocument) throws -> CustomRuleOperation {
        if let disable = try valueValidator.nonempty(document.disable, field: "disable") {
            return .disable(identifier: disable)
        }
        if let parent = try valueValidator.nonempty(document.extends, field: "extends") {
            if try valueValidator.nonempty(document.id, field: "id") != nil {
                return .inherited(parentIdentifier: parent)
            }
            return .override(parentIdentifier: parent)
        }
        if try valueValidator.nonempty(document.id, field: "id") != nil {
            return .add
        }
        throw valueValidator.failure(
            .missingRequiredField,
            "A custom rule must declare exactly one of 'id', 'extends', or 'disable'.",
            field: "id"
        )
    }

}
