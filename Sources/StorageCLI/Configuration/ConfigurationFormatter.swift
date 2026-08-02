import Foundation

/// Renders effective configuration and validation diagnostics in stable terminal order.
struct ConfigurationFormatter: Sendable {
    func show(_ state: ConfigurationState, homeDirectory: URL) -> String {
        let configuration = state.configuration
        return TerminalLayout.document(
            title: "Configuration",
            sections: [
                TerminalLayout.section(
                    "General",
                    rows: [
                        ("Theme", configuration.theme.rawValue.capitalized),
                        ("Logging", configuration.logging.level.rawValue.capitalized),
                    ]),
                TerminalLayout.section(
                    "Report",
                    rows: [
                        ("Default", configuration.report.defaultFormat.rawValue.uppercased()),
                        ("HTML theme", configuration.report.html.theme.rawValue.capitalized),
                        ("Open HTML", yesNo(configuration.report.html.open)),
                    ]),
                TerminalLayout.section(
                    "Output",
                    rows: [
                        ("Color", configuration.output.color.rawValue.capitalized),
                        ("Progress", enabled(configuration.output.progress)),
                        ("Unicode", enabled(configuration.output.unicode)),
                        ("Timestamps", enabled(configuration.output.timestamps)),
                    ]),
                TerminalLayout.section(
                    "Analysis",
                    rows: [
                        ("Analytics", enabled(configuration.analytics.enabled)),
                        ("Application limit", String(configuration.analytics.applicationLimit)),
                        ("Verbose explanations", enabled(configuration.explain.verbose)),
                    ]),
                TerminalLayout.section(
                    "Rule Sources",
                    rows: [
                        ("Rule packs", enabled(configuration.ruleSources.packsEnabled)),
                        ("Custom rules", enabled(configuration.ruleSources.customRulesEnabled)),
                        ("Strict validation", enabled(configuration.ruleSources.strictValidation)),
                    ]),
                TerminalLayout.section(
                    "Configuration File",
                    rows: [
                        ("Path", abbreviated(state.fileURL, homeDirectory: homeDirectory)),
                        ("Status", state.fileExists ? "Loaded" : "Using built-in defaults"),
                    ]),
            ]
        )
    }

    func validation(_ state: ConfigurationState, homeDirectory: URL) -> String {
        let diagnostics = state.diagnostics
        var sections = [
            TerminalLayout.section(
                "File",
                rows: [
                    ("Path", abbreviated(state.fileURL, homeDirectory: homeDirectory)),
                    ("Loaded", state.fileExists ? "Yes" : "No (optional)"),
                ])
        ]
        if !diagnostics.isEmpty {
            sections.append(
                TerminalLayout.section(
                    "Diagnostics",
                    lines: diagnostics.map(diagnostic)
                )
            )
        }
        sections.append(
            TerminalLayout.section(
                "Summary",
                rows: [
                    ("Errors", String(state.errors.count)),
                    ("Warnings", String(state.warnings.count)),
                    ("Result", state.isValid ? "Validation successful" : "Validation failed"),
                ])
        )
        return TerminalLayout.document(
            title: "Configuration Validation",
            lead: state.isValid ? "✓ Configuration is valid" : "✖ Configuration is invalid",
            sections: sections
        )
    }

    func diagnostic(_ diagnostic: ConfigurationDiagnostic) -> String {
        let marker: String
        switch diagnostic.severity {
        case .error: marker = "✖"
        case .warning: marker = "⚠"
        case .info: marker = "ℹ"
        }
        let line = diagnostic.line.map { "line \($0): " } ?? ""
        return "\(marker) \(line)\(diagnostic.message) [\(diagnostic.code.rawValue)]"
    }

    private func abbreviated(_ url: URL, homeDirectory: URL) -> String {
        let path = url.standardizedFileURL.path
        let home = homeDirectory.standardizedFileURL.path
        guard path == home || path.hasPrefix(home + "/") else {
            return path
        }
        return "~" + path.dropFirst(home.count)
    }

    private func enabled(_ value: Bool) -> String {
        value ? "Enabled" : "Disabled"
    }

    private func yesNo(_ value: Bool) -> String {
        value ? "Yes" : "No"
    }
}
