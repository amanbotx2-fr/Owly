import StorageCore

/// A deterministic, actionable terminal explanation for a typed CLI failure.
struct CLIErrorPresentation: Equatable, Sendable {
    let title: String
    let explanation: String
    let resource: String?
    let suggestions: [String]
    let exitCode: CLIExitCode

    func render() -> String {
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

    private func scannerPresentation(_ error: ScannerError) -> CLIErrorPresentation {
        switch error {
        case .permissionDenied(let path):
            permissionDeniedPresentation(path)
        case .itemNotFound(let path):
            missingPathPresentation(path)
        case .brokenSymbolicLink(let path):
            brokenSymbolicLinkPresentation(path)
        case .unsupportedURL(let value):
            unsupportedPathPresentation(value)
        case .excludedRoot(let path):
            excludedPathPresentation(path)
        case .metadataReadFailed(let path, _):
            filesystemReadPresentation(
                title: "Metadata unavailable",
                path: path
            )
        case .directoryEnumerationFailed(let path, _):
            filesystemReadPresentation(
                title: "Directory could not be read",
                path: path
            )
        case .arithmeticOverflow(let path):
            arithmeticOverflowPresentation(path)
        case .invalidConfiguration(let reason):
            scannerStatePresentation(
                title: "Invalid scan configuration",
                explanation: reason,
                suggestion: "Review the selected scan options."
            )
        case .cancelled:
            scannerStatePresentation(
                title: "Scan cancelled",
                explanation: "The storage scan stopped before it completed.",
                suggestion: "Run the command again when you are ready."
            )
        }
    }

    private func permissionDeniedPresentation(_ path: String) -> CLIErrorPresentation {
        scannerResourcePresentation(
            title: "Permission denied",
            explanation: "Owly could not access the requested filesystem item.",
            path: path,
            suggestions: [
                "Grant your terminal Full Disk Access in macOS System Settings.",
                "Scan another directory that your account can read.",
            ]
        )
    }

    private func brokenSymbolicLinkPresentation(_ path: String) -> CLIErrorPresentation {
        scannerResourcePresentation(
            title: "Broken symbolic link",
            explanation: "The requested symbolic link has no reachable destination.",
            path: path,
            suggestions: [
                "Repair or remove the symbolic link.",
                "Scan its containing directory instead.",
            ]
        )
    }

    private func unsupportedPathPresentation(_ path: String) -> CLIErrorPresentation {
        scannerResourcePresentation(
            title: "Unsupported path",
            explanation: "Owly can analyze local filesystem paths only.",
            path: path,
            suggestions: ["Provide an absolute or relative local path."]
        )
    }

    private func excludedPathPresentation(_ path: String) -> CLIErrorPresentation {
        scannerResourcePresentation(
            title: "Path excluded",
            explanation: "The requested path is excluded by the active scan configuration.",
            path: path,
            suggestions: ["Choose a path outside the excluded locations."]
        )
    }

    private func arithmeticOverflowPresentation(_ path: String) -> CLIErrorPresentation {
        scannerResourcePresentation(
            title: "Storage total is too large",
            explanation: "Owly could not represent the discovered storage total safely.",
            path: path,
            suggestions: ["Scan a smaller directory."]
        )
    }

    private func scannerResourcePresentation(
        title: String,
        explanation: String,
        path: String,
        suggestions: [String]
    ) -> CLIErrorPresentation {
        CLIErrorPresentation(
            title: title,
            explanation: explanation,
            resource: path,
            suggestions: suggestions,
            exitCode: exitCode
        )
    }

    private func scannerStatePresentation(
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

    private func missingPathPresentation(_ path: String) -> CLIErrorPresentation {
        CLIErrorPresentation(
            title: "Path not found",
            explanation: "Owly could not find the requested filesystem item.",
            resource: path,
            suggestions: [
                "Check the spelling and capitalization of the path.",
                "Use an existing file or directory.",
            ],
            exitCode: exitCode
        )
    }

    private func filesystemReadPresentation(
        title: String,
        path: String
    ) -> CLIErrorPresentation {
        CLIErrorPresentation(
            title: title,
            explanation: "Owly could not read the requested filesystem item safely.",
            resource: path,
            suggestions: [
                "Check the item's permissions.",
                "Retry with a readable parent directory.",
            ],
            exitCode: exitCode
        )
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
