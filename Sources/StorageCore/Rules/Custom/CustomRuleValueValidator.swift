import Foundation

struct CustomRuleValueValidator: Sendable {
    private let patternParser = PathPatternParser()

    func validateSchemaVersion(_ version: Int?) throws {
        guard let version else {
            return
        }
        guard RuleSchema.supports(RuleVersion(rawValue: version)) else {
            throw failure(
                .unsupportedSchemaVersion,
                "Custom-rule schema version \(version) is not supported.",
                field: "schemaVersion"
            )
        }
    }

    func recommendation(_ value: String?) throws -> String? {
        guard let value = try nonempty(value, field: "recommendation") else {
            return nil
        }
        let normalized = value.lowercased()
        guard ["safe", "safe-to-clean", "review", "keep"].contains(normalized) else {
            throw failure(
                .invalidRecommendation,
                "Recommendation '\(value)' is invalid; use safe, review, or keep.",
                field: "recommendation"
            )
        }
        return normalized == "safe-to-clean" ? "safe" : normalized
    }

    func confidence(_ value: Double?) throws -> Double? {
        guard let value else {
            return nil
        }
        guard value.isFinite, (0...100).contains(value) else {
            throw failure(
                .invalidConfidence,
                "Confidence must be between 0 and 1 or between 0 and 100 percent.",
                field: "confidence"
            )
        }
        return value > 1 ? value / 100 : value
    }

    func category(_ value: String?) throws -> RuleCategory? {
        guard let value = try nonempty(value, field: "category") else {
            return nil
        }
        guard let category = RuleCategory(rawValue: value.lowercased()) else {
            throw failure(
                .invalidCategory,
                "Category '\(value)' is not supported.",
                field: "category"
            )
        }
        return category
    }

    func risk(_ value: String?) throws -> RiskLevel? {
        guard let value = try nonempty(value, field: "risk") else {
            return nil
        }
        switch value.lowercased() {
        case "safe", "low":
            return .safe
        case "review", "medium":
            return .review
        case "critical", "high":
            return .critical
        default:
            throw failure(
                .invalidRisk,
                "Risk '\(value)' is invalid; use low, medium, or high.",
                field: "risk"
            )
        }
    }

    func patterns(_ patterns: [String]?) throws -> [String]? {
        guard let patterns else {
            return nil
        }
        guard !patterns.isEmpty else {
            throw failure(
                .missingRequiredField,
                "At least one path pattern is required.",
                field: "pathPatterns"
            )
        }

        var seen: Set<String> = []
        for pattern in patterns {
            guard seen.insert(pattern).inserted else {
                throw failure(
                    .duplicatePattern,
                    "Path pattern '\(pattern)' is duplicated in the custom rule.",
                    field: "pathPatterns"
                )
            }
            do {
                _ = try patternParser.parse(pattern)
            } catch {
                throw failure(
                    .malformedPattern,
                    "Path pattern '\(pattern)' is malformed or unsupported.",
                    field: "pathPatterns"
                )
            }
        }
        return patterns
    }

    func validatePriority(_ value: Int?) throws {
        guard let value else {
            return
        }
        guard RuleSchema.supportedPriorityRange.contains(value) else {
            throw failure(
                .invalidPriority,
                "Priority must be between 0 and 1000.",
                field: "priority"
            )
        }
    }

    func validateOptionalText(in document: CustomRuleDocument) throws {
        let fields: [(String, String?)] = [
            ("displayName", document.displayName),
            ("application", document.application),
            ("owner", document.owner),
            ("purpose", document.purpose),
            ("explanation", document.explanation),
            ("cleanupStrategy", document.cleanupStrategy),
            ("version", document.version),
            ("author", document.author),
            ("description", document.description),
            ("reason", document.reason),
        ]
        for (field, value) in fields {
            _ = try nonempty(value, field: field)
        }
    }

    func nonempty(_ value: String?, field: String) throws -> String? {
        guard let value else {
            return nil
        }
        guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw failure(
                .missingRequiredField,
                "Field '\(field)' cannot be empty.",
                field: field
            )
        }
        return value
    }

    func failure(
        _ code: CustomRuleDiagnosticCode,
        _ reason: String,
        field: String? = nil
    ) -> CustomRuleValidationFailure {
        CustomRuleValidationFailure(code: code, reason: reason, field: field)
    }
}

struct CustomRuleValidationFailure: Error {
    let code: CustomRuleDiagnosticCode
    let reason: String
    let field: String?
}
