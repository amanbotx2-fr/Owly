import Foundation
import StorageCore

struct RuleValidationFormatter: Sendable {
    func format(
        _ output: RuleValidationCommandOutput,
        verbose: Bool
    ) -> String {
        var sections: [[String]] = [
            TerminalLayout.section(
                "Scanning",
                lines: [abbreviatedPath(output.target)]
            ),
            fileSection(output.fileResults),
        ]

        let diagnostics = (output.errors + output.warnings + output.information)
            .sorted(by: diagnosticPrecedes)
        if !diagnostics.isEmpty {
            sections.append(diagnosticSection(diagnostics))
        }
        if verbose, !output.fileResults.isEmpty {
            sections.append(verboseSection(output.fileResults))
        }
        sections.append(summarySection(output))

        return TerminalLayout.document(
            title: "Rule Validation",
            sections: sections
        )
    }

    private func fileSection(_ files: [RuleValidationFileOutput]) -> [String] {
        guard !files.isEmpty else {
            return TerminalLayout.section(
                "Files",
                lines: ["No supported rule files found."]
            )
        }
        var lines = ["Files"]
        for file in files {
            lines.append("\(file.valid ? "✓" : "✖") \(file.file)")
            let label = file.rules == 1 ? "rule" : "rules"
            lines.append("  \(file.rules) \(label)")
        }
        return lines
    }

    private func diagnosticSection(
        _ diagnostics: [RuleValidationDiagnosticOutput]
    ) -> [String] {
        ["Diagnostics"]
            + diagnostics.map { diagnostic in
                let symbol =
                    switch diagnostic.severity {
                    case .error: "✖"
                    case .warning: "⚠"
                    case .info: "ℹ"
                    }
                let line = diagnostic.line.map { ":\($0)" } ?? ""
                let rule = diagnostic.rule.map { " [\($0)]" } ?? ""
                return "\(symbol) \(diagnostic.file)\(line)\(rule): \(diagnostic.message)"
            }
    }

    private func verboseSection(
        _ files: [RuleValidationFileOutput]
    ) -> [String] {
        var lines = ["Validation Details"]
        for file in files {
            let inheritance =
                file.inheritanceChain.isEmpty
                ? "None"
                : file.inheritanceChain.joined(separator: " -> ")
            let overriddenFields =
                file.overriddenFields.isEmpty
                ? "None"
                : file.overriddenFields.joined(separator: ", ")
            lines.append(file.file)
            lines.append("  Source file       \(file.file)")
            lines.append("  Schema version    \(optional(file.schemaVersion))")
            lines.append("  Parsed operation  \(operationName(file.operation))")
            lines.append("  Rule identifier   \(file.rule ?? "Unavailable")")
            lines.append("  Resolved parent   \(file.parent ?? "None")")
            lines.append("  Inheritance chain \(inheritance)")
            lines.append("  Overridden fields \(overriddenFields)")
        }
        return lines
    }

    private func summarySection(_ output: RuleValidationCommandOutput) -> [String] {
        TerminalLayout.section(
            "Summary",
            rows: [
                ("Files", CLIValueFormatter.count(output.files)),
                ("Rules", CLIValueFormatter.count(output.rules)),
                ("Errors", CLIValueFormatter.count(output.errors.count)),
                ("Warnings", CLIValueFormatter.count(output.warnings.count)),
                ("Result", output.success ? "Validation successful." : "Validation failed."),
            ]
        )
    }

    private func abbreviatedPath(_ path: String) -> String {
        NSString(string: path).abbreviatingWithTildeInPath
    }

    private func optional(_ value: Int?) -> String {
        value.map(String.init) ?? "Unavailable"
    }

    private func operationName(_ operation: CustomRuleValidationOperation?) -> String {
        guard let operation else {
            return "Unavailable"
        }
        return operation.rawValue.capitalized
    }

    private func diagnosticPrecedes(
        _ first: RuleValidationDiagnosticOutput,
        _ second: RuleValidationDiagnosticOutput
    ) -> Bool {
        if first.file != second.file {
            return first.file < second.file
        }
        if (first.rule ?? "") != (second.rule ?? "") {
            return (first.rule ?? "") < (second.rule ?? "")
        }
        if (first.line ?? .max) != (second.line ?? .max) {
            return (first.line ?? .max) < (second.line ?? .max)
        }
        return severityRank(first.severity) < severityRank(second.severity)
    }

    private func severityRank(_ severity: CustomRuleDiagnosticSeverity) -> Int {
        switch severity {
        case .error: 0
        case .warning: 1
        case .info: 2
        }
    }
}
