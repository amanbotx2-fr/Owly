import ArgumentParser
import StorageCore

/// Displays the immutable runtime registry and nonfatal custom-rule diagnostics.
struct RulesCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "rules",
        abstract: "Inspect built-in and user-defined storage rules.",
        usage: "owly rules [options]",
        discussion: CLIHelp.discussion(
            description:
                "Shows the active rule sources initialized at startup, including custom rules, "
                + "overrides, disabled built-ins, loaded files, and validation warnings.",
            examples: [
                "owly rules",
                "owly rules --no-color",
                "owly rules --json --pretty",
            ],
            output:
                "Prints deterministic registry statistics. Invalid custom files are reported "
                + "without preventing valid rules from loading."
        )
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    var frameworkCommandName: String {
        "rules"
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let report = try context.engine.ruleRuntimeReport()
        let message =
            context.configuration.outputFormat == .json
            ? compatibilityMessage
            : terminalMessage(report)

        return OutputDocument(
            status: .success,
            message: message,
            fields: [
                "command": frameworkCommandName,
                "status": "registered",
            ]
        )
    }

    private func terminalMessage(_ report: RuleRuntimeReport) -> String {
        var sections = [
            TerminalLayout.section(
                "Registry",
                rows: [
                    ("Built-in rules", CLIValueFormatter.count(report.builtInRuleCount)),
                    ("Custom rules", CLIValueFormatter.count(report.customRuleCount)),
                    ("Overrides", CLIValueFormatter.count(report.overrideCount)),
                    ("Disabled", CLIValueFormatter.count(report.disabledCount)),
                ]
            )
        ]

        if report.loadedFiles.isEmpty, report.diagnostics.isEmpty {
            sections.append(
                TerminalLayout.section(
                    "Custom Rules",
                    lines: ["No custom rules installed."]
                )
            )
        } else {
            sections.append(
                TerminalLayout.section(
                    "Loaded Files",
                    lines: report.loadedFiles.isEmpty ? ["None"] : report.loadedFiles
                )
            )
            if !report.diagnostics.isEmpty {
                sections.append(
                    TerminalLayout.section(
                        "Validation Warnings",
                        lines: report.diagnostics.map(diagnosticLine)
                    )
                )
            }
        }

        return TerminalLayout.document(
            title: "Rules",
            lead: report.diagnostics.isEmpty
                ? "✓ Runtime registry ready"
                : "⚠ Runtime registry loaded with warnings",
            sections: sections
        )
    }

    private func diagnosticLine(_ diagnostic: CustomRuleDiagnostic) -> String {
        let location = diagnostic.line.map { ":\($0)" } ?? ""
        return "\(diagnostic.file)\(location): \(diagnostic.reason)"
    }

    private var compatibilityMessage: String {
        TerminalLayout.document(
            title: frameworkCommandName.capitalized,
            lead: "ℹ Command available",
            sections: [
                TerminalLayout.section(
                    "Details",
                    rows: [
                        ("Command", frameworkCommandName),
                        ("Status", "Registered"),
                    ]
                )
            ]
        )
    }
}
