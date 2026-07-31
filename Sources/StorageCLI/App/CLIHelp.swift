enum CLIHelp {
    static func discussion(
        description: String,
        examples: [String],
        output: String,
        exitCodes: [CLIExitCode] = CLIExitCode.standardCommandCases
    ) -> String {
        let examplesText =
            examples
            .map { "  \($0)" }
            .joined(separator: "\n")
        let exitCodeText =
            exitCodes
            .map { "  \($0.rawValue)  \($0.helpDescription)" }
            .joined(separator: "\n")

        return """
            DESCRIPTION:
              \(description)

            EXAMPLES:
            \(examplesText)

            OUTPUT:
              \(output)

            EXIT CODES:
            \(exitCodeText)
            """
    }
}

private extension CLIExitCode {
    static var standardCommandCases: [CLIExitCode] {
        allCases.filter { $0 != .generalFailure && $0 != .validationFailed }
    }

    var helpDescription: String {
        switch self {
        case .success:
            "Command completed successfully."
        case .generalFailure:
            "Rule validation could not complete because of an internal failure."
        case .validationFailed:
            "One or more custom-rule validation errors were found."
        case .usage:
            "Arguments or presentation options were invalid."
        case .dataError:
            "Storage analysis data or bundled rules were invalid."
        case .noInput:
            "The requested path does not exist or cannot be resolved."
        case .unavailable:
            "The requested command is unavailable."
        case .software:
            "Owly could not encode, render, or complete the request."
        case .noPermission:
            "macOS denied access to the requested path."
        }
    }
}
