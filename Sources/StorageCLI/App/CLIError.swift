import Foundation
import StorageCore

/// Typed failures exposed at Owly's command-line boundary.
public enum CLIError: Error, Equatable, Sendable {
    /// Argument Parser rejected the supplied command line.
    case invalidArguments(message: String)

    /// Parsed global options form an invalid CLI configuration.
    case invalidConfiguration(message: String)

    /// A registered command cannot execute in the current application state.
    case commandUnavailable(name: String)

    /// The StorageCore façade rejected an analysis request.
    case engine(StorageEngineError)

    /// A structured response could not be encoded.
    case outputEncodingFailed

    /// Report presentation or file delivery failed.
    case report(ReportError)

    /// A requested custom-rule validation target could not be accessed.
    case ruleValidationInput(CustomRuleValidationInputError)

    /// Custom-rule validation could not complete because of an internal failure.
    case ruleValidationInternalFailure

    /// An explicit Rule Authoring Toolkit file operation failed safely.
    case ruleAuthoringFile(RuleAuthoringFileError)

    /// Persistent configuration could not be read, written, reset, or opened.
    case persistentConfiguration(ConfigurationStoreError)

    /// An unknown implementation failure reached the application boundary.
    case internalFailure

    /// The deterministic process status associated with this failure.
    public var exitCode: CLIExitCode {
        switch self {
        case .invalidArguments, .invalidConfiguration:
            .usage
        case .commandUnavailable:
            .unavailable
        case .engine(let error):
            Self.exitCode(for: error)
        case .ruleValidationInput:
            .noPermission
        case .ruleValidationInternalFailure:
            .generalFailure
        case .ruleAuthoringFile(let error):
            switch error {
            case .destinationExists, .invalidDestination:
                .usage
            case .writeFailed:
                .noPermission
            }
        case .persistentConfiguration:
            .noPermission
        case .outputEncodingFailed, .report, .internalFailure:
            .software
        }
    }

    private static func exitCode(for error: StorageEngineError) -> CLIExitCode {
        switch error {
        case .scanner(.permissionDenied),
            .scanner(.permissionDeniedWithDiagnostics):
            .noPermission
        case .scanner(.itemNotFound), .scanner(.brokenSymbolicLink):
            .noInput
        case .scanner, .ruleLoading, .ruleCompilation, .ruleResolution, .intelligence:
            .dataError
        case .unexpected:
            .software
        }
    }
}

extension CLIError: LocalizedError {
    /// A stable user-facing description that never prints raw Swift errors.
    public var errorDescription: String? {
        switch self {
        case .invalidArguments(let message), .invalidConfiguration(let message):
            message
        case .commandUnavailable(let name):
            "The '\(name)' command is unavailable."
        case .engine(let error):
            error.errorDescription ?? "Storage analysis failed."
        case .outputEncodingFailed:
            "Owly could not encode the requested output."
        case .report(let error):
            error.errorDescription ?? "Owly could not produce the requested report."
        case .ruleValidationInput(let error):
            switch error {
            case .notFound(let path):
                "The rule validation target does not exist: \(path)"
            case .unreadable(let path):
                "The rule validation target could not be read: \(path)"
            }
        case .ruleValidationInternalFailure:
            "Owly could not complete rule validation."
        case .ruleAuthoringFile(let error):
            switch error {
            case .destinationExists(let path):
                "The authoring destination already exists: \(path)"
            case .invalidDestination(let path):
                "The authoring destination is invalid: \(path)"
            case .writeFailed(let path):
                "Owly could not write the authoring artifact: \(path)"
            }
        case .persistentConfiguration(let error):
            switch error {
            case .readFailed(let path):
                "Owly could not read the configuration file: \(path)"
            case .writeFailed(let path):
                "Owly could not write the configuration file: \(path)"
            case .resetFailed(let path):
                "Owly could not reset the configuration file: \(path)"
            }
        case .internalFailure:
            "Owly could not complete the command."
        }
    }
}
