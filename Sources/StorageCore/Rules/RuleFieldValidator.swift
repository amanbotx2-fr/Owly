import Foundation

struct RuleFieldValidator: Sendable {
    private let parser = PathPatternParser()
    private let macOSVersionValidator = MacOSVersionValidator()

    func validateAndParse(_ ruleFile: RuleFile) throws -> [PathPattern] {
        try validateSchemaAndRequiredText(in: ruleFile)
        let parsedPatterns = try validateAndParsePatterns(in: ruleFile)
        try validateReferencesAndConfidence(in: ruleFile)
        try validateMetadata(in: ruleFile)
        return parsedPatterns
    }

    private func validateSchemaAndRequiredText(in ruleFile: RuleFile) throws {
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
    }

    private func validateAndParsePatterns(
        in ruleFile: RuleFile
    ) throws -> [PathPattern] {
        guard !ruleFile.pathPatterns.isEmpty else {
            throw RuleError.missingPathPatterns(ruleID: ruleFile.id)
        }

        var parsedPatterns: [PathPattern] = []
        parsedPatterns.reserveCapacity(ruleFile.pathPatterns.count)

        for (index, pattern) in ruleFile.pathPatterns.enumerated() {
            try validateRequired(
                pattern,
                field: "pathPatterns[\(index)]",
                ruleID: ruleFile.id
            )

            do {
                parsedPatterns.append(try parser.parse(pattern))
            } catch let error as PathPatternError {
                throw RuleValidationIssue.malformedPathPattern(
                    ruleID: ruleFile.id,
                    patternIndex: index,
                    pattern: pattern,
                    reason: error
                )
            }
        }
        return parsedPatterns
    }

    private func validateReferencesAndConfidence(in ruleFile: RuleFile) throws {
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

    private func validateMetadata(in ruleFile: RuleFile) throws {
        if ruleFile.schemaVersion == .version2 {
            try validateRequiredVersionTwoMetadata(in: ruleFile)
        }

        try validateOptionalTextMetadata(in: ruleFile)

        if let priority = ruleFile.priority {
            guard RuleSchema.supportedPriorityRange.contains(priority) else {
                throw RuleValidationIssue.invalidPriority(
                    ruleID: ruleFile.id,
                    value: priority
                )
            }
        }
        if let supportedVersions = ruleFile.supportedMacOSVersions {
            try macOSVersionValidator.validate(
                supportedVersions,
                ruleID: ruleFile.id
            )
        }
    }

    private func validateRequiredVersionTwoMetadata(in ruleFile: RuleFile) throws {
        try requireMetadata(
            ruleFile.displayName,
            field: "displayName",
            ruleID: ruleFile.id
        )
        try requireMetadata(
            ruleFile.version,
            field: "version",
            ruleID: ruleFile.id
        )
        try requireMetadata(
            ruleFile.author,
            field: "author",
            ruleID: ruleFile.id
        )
        guard ruleFile.supportedMacOSVersions != nil else {
            throw RuleValidationIssue.missingMetadata(
                field: "supportedMacOSVersions",
                ruleID: ruleFile.id
            )
        }
        try requireMetadata(
            ruleFile.description,
            field: "description",
            ruleID: ruleFile.id
        )
        guard ruleFile.priority != nil else {
            throw RuleValidationIssue.missingMetadata(
                field: "priority",
                ruleID: ruleFile.id
            )
        }
    }

    private func validateOptionalTextMetadata(in ruleFile: RuleFile) throws {
        if let displayName = ruleFile.displayName {
            try validateRequired(
                displayName,
                field: "displayName",
                ruleID: ruleFile.id
            )
        }
        if let version = ruleFile.version {
            try validateRequired(version, field: "version", ruleID: ruleFile.id)
        }
        if let author = ruleFile.author {
            try validateRequired(author, field: "author", ruleID: ruleFile.id)
        }
        if let description = ruleFile.description {
            try validateRequired(
                description,
                field: "description",
                ruleID: ruleFile.id
            )
        }
    }

    private func requireMetadata(
        _ value: String?,
        field: String,
        ruleID: String
    ) throws {
        guard let value else {
            throw RuleValidationIssue.missingMetadata(field: field, ruleID: ruleID)
        }
        try validateRequired(value, field: field, ruleID: ruleID)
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

private struct MacOSVersionValidator {
    func validate(
        _ versions: SupportedMacOSVersions,
        ruleID: String
    ) throws {
        let minimum = try parsedVersion(
            versions.minimum,
            field: "supportedMacOSVersions.minimum",
            ruleID: ruleID
        )
        let maximum = try parsedVersion(
            versions.maximum,
            field: "supportedMacOSVersions.maximum",
            ruleID: ruleID
        )

        if let minimum, let maximum, compare(minimum, maximum) == .orderedDescending {
            throw RuleValidationIssue.invalidMacOSVersionRange(
                minimum: versions.minimum ?? "",
                maximum: versions.maximum ?? "",
                ruleID: ruleID
            )
        }
    }

    private func parsedVersion(
        _ value: String?,
        field: String,
        ruleID: String
    ) throws -> [Int]? {
        guard let value else {
            return nil
        }

        let components = value.split(
            separator: ".",
            omittingEmptySubsequences: false
        )
        guard
            !components.isEmpty,
            components.count <= 3,
            components.allSatisfy({ component in
                !component.isEmpty && component.allSatisfy(\.isNumber)
            })
        else {
            throw RuleValidationIssue.invalidMacOSVersion(
                field: field,
                value: value,
                ruleID: ruleID
            )
        }

        let parsed = components.compactMap { Int($0) }
        guard parsed.count == components.count else {
            throw RuleValidationIssue.invalidMacOSVersion(
                field: field,
                value: value,
                ruleID: ruleID
            )
        }
        return parsed
    }

    private func compare(_ first: [Int], _ second: [Int]) -> ComparisonResult {
        let componentCount = max(first.count, second.count)

        for index in 0..<componentCount {
            let firstValue = index < first.count ? first[index] : 0
            let secondValue = index < second.count ? second[index] : 0

            if firstValue < secondValue {
                return .orderedAscending
            }
            if firstValue > secondValue {
                return .orderedDescending
            }
        }
        return .orderedSame
    }
}
