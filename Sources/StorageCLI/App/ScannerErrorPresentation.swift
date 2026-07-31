import StorageCore

extension CLIError {
    func scannerPresentation(_ error: ScannerError) -> CLIErrorPresentation {
        switch error {
        case .permissionDenied, .permissionDeniedWithDiagnostics:
            permissionDeniedPresentation(error)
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

    private func permissionDeniedPresentation(
        _ error: ScannerError
    ) -> CLIErrorPresentation {
        let path: String
        let diagnostic: ScannerDiagnostic?
        switch error {
        case .permissionDenied(let deniedPath):
            path = deniedPath
            diagnostic = nil
        case .permissionDeniedWithDiagnostics(let deniedPath, let context):
            path = deniedPath
            diagnostic = context
        default:
            path = "Unknown path"
            diagnostic = nil
        }

        return scannerResourcePresentation(
            title: "Permission denied",
            explanation: "Owly could not access the requested filesystem item.",
            path: path,
            suggestions: [
                "Grant your terminal Full Disk Access in macOS System Settings.",
                "Scan another directory that your account can read.",
            ],
            diagnostics: diagnostic.map(scannerDiagnosticLines) ?? []
        )
    }

    private func scannerDiagnosticLines(
        _ diagnostic: ScannerDiagnostic
    ) -> [String] {
        [
            "Path: \(diagnostic.path)",
            "API: \(diagnostic.api.rawValue)",
            "Cocoa error code: \(errorCode(diagnostic.cocoaErrorCode))",
            "POSIX error code: \(errorCode(diagnostic.posixErrorCode))",
            "Reason: \(diagnostic.reason)",
        ]
    }

    private func errorCode(_ code: Int?) -> String {
        code.map(String.init) ?? "Unavailable"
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
        suggestions: [String],
        diagnostics: [String] = []
    ) -> CLIErrorPresentation {
        CLIErrorPresentation(
            title: title,
            explanation: explanation,
            resource: path,
            suggestions: suggestions,
            exitCode: exitCode,
            diagnostics: diagnostics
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
}
