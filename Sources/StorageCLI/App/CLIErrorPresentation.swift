import StorageCore

/// A deterministic, actionable terminal explanation for a typed CLI failure.
struct CLIErrorPresentation: Equatable, Sendable {
    let title: String
    let explanation: String
    let resource: String?
    let suggestions: [String]
    let exitCode: CLIExitCode
    let diagnostics: [String]

    init(
        title: String,
        explanation: String,
        resource: String?,
        suggestions: [String],
        exitCode: CLIExitCode,
        diagnostics: [String] = []
    ) {
        self.title = title
        self.explanation = explanation
        self.resource = resource
        self.suggestions = suggestions
        self.exitCode = exitCode
        self.diagnostics = diagnostics
    }

    func render(showDiagnostics: Bool = false) -> String {
        var lines = [
            "Error: \(title)",
            "",
            explanation,
        ]

        if let resource {
            lines.append("")
            lines.append("Affected resource:")
            lines.append("  \(resource)")
        }

        if !suggestions.isEmpty {
            lines.append("")
            lines.append("Suggestions:")
            lines.append(
                contentsOf: suggestions.map {
                    TerminalLayout.bullet($0)
                }
            )
        }

        if showDiagnostics, !diagnostics.isEmpty {
            lines.append("")
            lines.append("Diagnostics:")
            lines.append(contentsOf: diagnostics.map { "  \($0)" })
        }

        lines.append("")
        lines.append("Exit code: \(exitCode.rawValue)")
        return lines.joined(separator: "\n")
    }
}

extension CLIError {
    var presentation: CLIErrorPresentation {
        switch self {
        case .invalidArguments(let message):
            CLIErrorPresentation(
                title: "Invalid arguments",
                explanation: cleanedParserMessage(message),
                resource: nil,
                suggestions: [
                    "Run 'owly --help' to see all commands.",
                    "Run 'owly <command> --help' for command-specific examples.",
                ],
                exitCode: exitCode
            )
        case .invalidConfiguration(let message):
            CLIErrorPresentation(
                title: "Invalid configuration",
                explanation: message,
                resource: nil,
                suggestions: [
                    "Review the supplied options and environment values.",
                    "Run the command with '--help' to see supported values.",
                ],
                exitCode: exitCode
            )
        case .commandUnavailable(let name):
            CLIErrorPresentation(
                title: "Command unavailable",
                explanation: "Owly cannot run the requested command in this build.",
                resource: name,
                suggestions: [
                    "Run 'owly --help' to see the available commands."
                ],
                exitCode: exitCode
            )
        case .engine(let error):
            enginePresentation(error)
        case .outputEncodingFailed:
            CLIErrorPresentation(
                title: "Output encoding failed",
                explanation: "Owly could not encode the requested response.",
                resource: nil,
                suggestions: [
                    "Retry without '--pretty'.",
                    "Use terminal output if JSON output is not required.",
                ],
                exitCode: exitCode
            )
        case .report(let error):
            reportPresentation(error)
        case .ruleValidationInput(let error):
            validationInputPresentation(error)
        case .ruleValidationInternalFailure:
            CLIErrorPresentation(
                title: "Rule validation failed",
                explanation: "Owly could not complete rule validation safely.",
                resource: nil,
                suggestions: [
                    "Retry with '--verbose' for structured diagnostics.",
                    "Verify that the Owly installation includes its bundled rules.",
                ],
                exitCode: exitCode
            )
        case .ruleAuthoringFile(let error):
            authoringFilePresentation(error)
        case .persistentConfiguration(let error):
            configurationPresentation(error)
        case .internalFailure:
            CLIErrorPresentation(
                title: "Command failed",
                explanation: "Owly could not complete the command safely.",
                resource: nil,
                suggestions: [
                    "Retry with '--verbose' for structured diagnostics.",
                    "If the problem continues, report it with the command you ran.",
                ],
                exitCode: exitCode
            )
        }
    }

    private func authoringFilePresentation(
        _ error: RuleAuthoringFileError
    ) -> CLIErrorPresentation {
        let title: String
        let resource: String
        switch error {
        case .destinationExists(let path):
            title = "Authoring destination already exists"
            resource = path
        case .invalidDestination(let path):
            title = "Invalid authoring destination"
            resource = path
        case .writeFailed(let path):
            title = "Authoring artifact could not be written"
            resource = path
        }
        return CLIErrorPresentation(
            title: title,
            explanation: "Owly did not replace or partially publish the requested template.",
            resource: resource,
            suggestions: [
                "Choose a new writable destination.",
                "Use '--dry-run' to inspect a Rule Pack template without writing files.",
            ],
            exitCode: exitCode
        )
    }

    private func configurationPresentation(
        _ error: ConfigurationStoreError
    ) -> CLIErrorPresentation {
        let title: String
        let resource: String
        switch error {
        case .readFailed(let path):
            title = "Configuration could not be read"
            resource = path
        case .writeFailed(let path):
            title = "Configuration could not be written"
            resource = path
        case .resetFailed(let path):
            title = "Configuration could not be reset"
            resource = path
        }
        return CLIErrorPresentation(
            title: title,
            explanation: "Owly could not update the persistent configuration safely.",
            resource: resource,
            suggestions: [
                "Check that the configuration directory is writable.",
                "Run 'owly config path' to inspect the configured location.",
            ],
            exitCode: exitCode
        )
    }

    private func validationInputPresentation(
        _ error: CustomRuleValidationInputError
    ) -> CLIErrorPresentation {
        let title: String
        let resource: String
        switch error {
        case .notFound(let path):
            title = "Rule path not found"
            resource = path
        case .unreadable(let path):
            title = "Rule path is not readable"
            resource = path
        }
        return CLIErrorPresentation(
            title: title,
            explanation: "Owly could not read the requested rule validation target.",
            resource: resource,
            suggestions: [
                "Check that the path exists and is readable.",
                "Validate a different rule file or directory.",
            ],
            exitCode: exitCode
        )
    }

    private func enginePresentation(_ error: StorageEngineError) -> CLIErrorPresentation {
        switch error {
        case .scanner(let scannerError):
            scannerPresentation(scannerError)
        case .ruleLoading(let ruleError):
            rulePresentation(ruleError)
        case .ruleCompilation:
            genericDataPresentation(
                title: "Rule compilation failed",
                explanation: "Owly could not prepare its storage rules.",
                suggestion: "Verify that the installed Owly resources are complete."
            )
        case .ruleResolution:
            genericDataPresentation(
                title: "Rule resolution failed",
                explanation: "Owly could not resolve its storage classifications.",
                suggestion: "Retry the command and report the issue if it continues."
            )
        case .intelligence:
            genericDataPresentation(
                title: "Analysis data was inconsistent",
                explanation: "Owly could not safely interpret the completed analysis.",
                suggestion: "Retry the scan and report the issue if it continues."
            )
        case .unexpected(let stage):
            CLIErrorPresentation(
                title: "Storage analysis failed",
                explanation: "Owly could not complete the \(stage.rawValue) stage.",
                resource: nil,
                suggestions: [
                    "Retry with '--verbose' for structured diagnostics.",
                    "Scan a smaller directory to isolate the problem.",
                ],
                exitCode: exitCode
            )
        }
    }

    private func rulePresentation(_ error: RuleError) -> CLIErrorPresentation {
        let title: String
        let resource: String?

        switch error {
        case .malformedJSON(let source):
            title = "Invalid rule JSON"
            resource = source
        case .fileReadFailed(let path), .directoryReadFailed(let path):
            title = "Rule resource unavailable"
            resource = path
        case .unsupportedURL(let value):
            title = "Unsupported rule location"
            resource = value
        case .bundledRulesUnavailable:
            title = "Bundled rules unavailable"
            resource = nil
        default:
            title = "Invalid storage rule"
            resource = nil
        }

        return CLIErrorPresentation(
            title: title,
            explanation: error.errorDescription ?? "Owly could not load its storage rules.",
            resource: resource,
            suggestions: [
                "Verify that Owly's bundled rule resources are intact.",
                "Validate custom rule JSON before retrying.",
            ],
            exitCode: exitCode
        )
    }

    private func reportPresentation(_ error: ReportError) -> CLIErrorPresentation {
        switch error {
        case .outputWriteFailed(let path):
            CLIErrorPresentation(
                title: "Report could not be written",
                explanation: "Owly could not save the rendered report.",
                resource: path,
                suggestions: [
                    "Choose a writable output directory.",
                    "Check that the destination is not a directory or locked file.",
                ],
                exitCode: exitCode
            )
        case .outputOpenFailed(let path):
            CLIErrorPresentation(
                title: "Report could not be opened",
                explanation: "Owly saved the HTML report, but macOS did not open it.",
                resource: path,
                suggestions: [
                    "Open the saved report from Finder or a web browser.",
                    "Verify that macOS has a default application for HTML files.",
                ],
                exitCode: exitCode
            )
        case .renderingFailed(let format):
            CLIErrorPresentation(
                title: "Report rendering failed",
                explanation: "Owly could not render the \(format.rawValue) report.",
                resource: format.rawValue,
                suggestions: [
                    "Select another report format and retry."
                ],
                exitCode: exitCode
            )
        }
    }

    private func genericDataPresentation(
        title: String,
        explanation: String,
        suggestion: String
    ) -> CLIErrorPresentation {
        CLIErrorPresentation(
            title: title,
            explanation: explanation,
            resource: nil,
            suggestions: [suggestion],
            exitCode: exitCode
        )
    }

    private func cleanedParserMessage(_ message: String) -> String {
        guard message.hasPrefix("Error: ") else {
            return message
        }
        return String(message.dropFirst("Error: ".count))
    }
}
