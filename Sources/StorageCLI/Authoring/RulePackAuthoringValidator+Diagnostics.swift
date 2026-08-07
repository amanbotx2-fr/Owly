import Foundation
import StorageCore

extension RulePackAuthoringValidator {
    func authoringDiagnostic(
        _ diagnostic: CustomRuleDiagnostic
    ) -> RuleAuthoringDiagnosticOutput {
        self.diagnostic(
            code: diagnostic.code.rawValue,
            severity: diagnostic.severity,
            file: diagnostic.file,
            ruleIdentifier: diagnostic.ruleIdentifier,
            line: diagnostic.line,
            message: diagnostic.reason,
            suggestion: suggestion(for: diagnostic.code)
        )
    }

    func authoringDiagnostic(
        _ diagnostic: RuleFixtureDiagnostic
    ) -> RuleAuthoringDiagnosticOutput {
        self.diagnostic(
            code: "fixture-\(diagnostic.code.rawValue)",
            severity: diagnostic.severity,
            file: diagnostic.file,
            ruleIdentifier: diagnostic.fixtureName,
            line: nil,
            message: diagnostic.message,
            suggestion: "Correct the fixture input or its declared production expectation."
        )
    }

    // swiftlint:disable:next function_parameter_count
    func diagnostic(
        code: String,
        severity: CustomRuleDiagnosticSeverity,
        file: String,
        ruleIdentifier: String?,
        line: Int? = nil,
        message: String,
        suggestion: String
    ) -> RuleAuthoringDiagnosticOutput {
        RuleAuthoringDiagnosticOutput(
            code: code,
            severity: severity,
            file: file,
            ruleIdentifier: ruleIdentifier,
            line: line,
            message: message,
            suggestion: suggestion
        )
    }

    func sorted(
        _ diagnostics: [RuleAuthoringDiagnosticOutput]
    ) -> [RuleAuthoringDiagnosticOutput] {
        diagnostics.sorted { lhs, rhs in
            let lhsKey = diagnosticSortKey(lhs)
            let rhsKey = diagnosticSortKey(rhs)
            return lhsKey.lexicographicallyPrecedes(rhsKey)
        }
    }

    func diagnosticSortKey(_ diagnostic: RuleAuthoringDiagnosticOutput) -> [String] {
        [
            diagnostic.file,
            diagnostic.ruleIdentifier ?? "",
            String(format: "%020d", diagnostic.line ?? 0),
            String(severityOrder(diagnostic.severity)),
            diagnostic.code,
            diagnostic.message,
        ]
    }

    func severityOrder(_ severity: CustomRuleDiagnosticSeverity) -> Int {
        switch severity {
        case .error: 0
        case .warning: 1
        case .info: 2
        }
    }

    func suggestion(for code: CustomRuleDiagnosticCode) -> String {
        switch code {
        case .incompatiblePackVersion:
            "Lower minimumOwlyVersion or validate with a compatible Owly release."
        case .duplicateIdentifier, .duplicatePackIdentifier:
            "Assign a globally unique identifier."
        case .duplicatePattern:
            "Remove the duplicate path or narrow one conflicting rule."
        case .unsupportedManifestField, .unsupportedField:
            "Remove the field or move it into supported rule-authored metadata."
        case .missingPackManifest:
            "Generate a schema-version-1 manifest at the pack root."
        case .missingPackRulesDirectory:
            "Create rules/ and add at least one validated rule document."
        default:
            "Correct the reported field and run validation again."
        }
    }
}

extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen: Set<Element> = []
        return filter { seen.insert($0).inserted }
    }
}
