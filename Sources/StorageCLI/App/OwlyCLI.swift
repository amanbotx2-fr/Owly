import ArgumentParser
import Darwin
import Foundation
import StorageCore

/// The result of parsing, executing, and rendering one command.
public struct CLIExecution: Equatable, Sendable {
    /// The deterministic process status.
    public let exitCode: CLIExitCode

    /// The fully rendered standard output or error text.
    public let output: String

    /// Creates a completed CLI execution.
    public init(exitCode: CLIExitCode, output: String) {
        self.exitCode = exitCode
        self.output = output
    }
}

protocol ContextualCommand: ParsableCommand {
    var globalOptions: GlobalOptions { get }
    var frameworkCommandName: String { get }

    func execute(in context: CLIContext) async throws -> OutputDocument
    func exitCode(for document: OutputDocument) -> CLIExitCode
}

extension ContextualCommand {
    func exitCode(for _: OutputDocument) -> CLIExitCode {
        .success
    }

    func execute(in _: CLIContext) async throws -> OutputDocument {
        OutputDocument(
            status: .success,
            message: TerminalLayout.document(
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
            ),
            fields: [
                "command": frameworkCommandName,
                "status": "registered",
            ]
        )
    }
}

/// Owns command parsing, dependency injection, output selection, and process error mapping.
@main
public struct OwlyCLI: Sendable {
    /// The semantic version exposed by the executable.
    public static let version = OwlyCore.version

    private let context: CLIContext

    /// Creates an application runner with an immutable shared context.
    public init(context: CLIContext = CLIContext()) {
        self.context = context
    }

    /// Parses and executes command arguments without terminating the current process.
    public func run(arguments: [String]) async -> CLIExecution {
        if arguments.contains("--version") {
            return CLIExecution(
                exitCode: .success,
                output: Self.version
            )
        }

        do {
            let parsedCommand = try OwlyCommand.parseAsRoot(arguments)
            return await run(parsedCommand, arguments: arguments)
        } catch let cleanExit as CleanExit {
            return render(
                OutputDocument(
                    status: .success,
                    message: helpMessage(
                        for: arguments,
                        fallback: OwlyCommand.fullMessage(for: cleanExit)
                    ),
                    fields: ["command": "help"]
                ),
                exitCode: .success,
                context: context
            )
        } catch let error as CLIError {
            return render(error: error)
        } catch let error as StorageEngineError {
            return render(error: .engine(error))
        } catch {
            let message = OwlyCommand.fullMessage(for: error)
            let cliError =
                message.isEmpty
                ? CLIError.internalFailure
                : CLIError.invalidArguments(message: message)
            return render(error: cliError)
        }
    }

    private func run(
        _ parsedCommand: any ParsableCommand,
        arguments: [String]
    ) async -> CLIExecution {
        guard let command = parsedCommand as? any ContextualCommand else {
            return renderHelp(for: arguments)
        }
        let configuration = command.globalOptions.configuration(
            overriding: context.configuration
        )
        let commandContext = context.replacingConfiguration(configuration)
        let hasInvalidConfiguration =
            !commandContext.persistentConfiguration.isValid
            && !(command is any ConfigurationCommand)
        if hasInvalidConfiguration {
            return render(
                error: configurationStartupError(commandContext.persistentConfiguration),
                context: commandContext
            )
        }
        if let loggingError = commandContext.loggingConfigurationError {
            return render(error: loggingError, context: commandContext)
        }
        return await execute(command, in: commandContext)
    }

    /// Parses process arguments, writes one rendered response, and exits deterministically.
    public static func main() async {
        let execution = await OwlyCLI(
            context: CLIContext.loadingPersistentConfiguration()
        ).run(
            arguments: Array(CommandLine.arguments.dropFirst())
        )
        emit(execution)
        Darwin.exit(execution.exitCode.rawValue)
    }

    private func configurationStartupError(_ state: ConfigurationState) -> CLIError {
        if state.errors.contains(where: { $0.code == .unreadableFile }) {
            return .persistentConfiguration(.readFailed(state.fileURL.path))
        }
        let details = state.errors.map { diagnostic in
            let line = diagnostic.line.map { "line \($0): " } ?? ""
            return line + diagnostic.message
        }.joined(separator: " ")
        return .invalidConfiguration(
            message: details.isEmpty ? "The persistent configuration is invalid." : details
        )
    }

    private func helpMessage(
        for arguments: [String],
        fallback: @autoclosure () -> String
    ) -> String {
        let requestedCommandName =
            arguments.first == "help"
            ? arguments.dropFirst().first
            : arguments.first

        guard
            let requestedCommandName,
            let message = OwlyCommand.helpMessage(
                forCommandNamed: requestedCommandName
            )
        else {
            return fallback()
        }

        return message
    }

    private func renderHelp(for arguments: [String]) -> CLIExecution {
        return render(
            OutputDocument(
                status: .success,
                message: helpMessage(
                    for: arguments,
                    fallback: OwlyCommand.helpMessage()
                ),
                fields: ["command": "owly"]
            ),
            exitCode: .success,
            context: context
        )
    }

    private func execute(
        _ command: any ContextualCommand,
        in context: CLIContext
    ) async -> CLIExecution {
        logCommand(.debug, event: "command.started", command: command, in: context)

        do {
            let document = try await command.execute(in: context)
            logCommand(
                .trace,
                event: "command.rendering",
                command: command,
                metadata: ["format": context.configuration.outputFormat.rawValue],
                in: context
            )
            let execution = render(
                document,
                exitCode: command.exitCode(for: document),
                context: context
            )
            logCommand(
                .info,
                event: "command.completed",
                command: command,
                metadata: ["exitCode": String(execution.exitCode.rawValue)],
                in: context
            )
            return execution
        } catch let error as CLIError {
            return failedExecution(error, command: command, context: context)
        } catch let error as StorageEngineError {
            return failedExecution(.engine(error), command: command, context: context)
        } catch {
            return failedExecution(.internalFailure, command: command, context: context)
        }
    }

    private func failedExecution(
        _ error: CLIError,
        command: any ContextualCommand,
        context: CLIContext
    ) -> CLIExecution {
        logCommand(
            .debug,
            event: "command.failed",
            command: command,
            metadata: ["exitCode": String(error.exitCode.rawValue)],
            in: context
        )
        return render(error: error, context: context)
    }

    private func logCommand(
        _ level: LogLevel,
        event: String,
        command: any ContextualCommand,
        metadata: [String: String] = [:],
        in context: CLIContext
    ) {
        context.logger.log(
            level,
            event,
            metadata: metadata.merging(
                ["command": command.frameworkCommandName],
                uniquingKeysWith: { current, _ in current }
            )
        )
    }

    private func render(
        error: CLIError,
        context: CLIContext? = nil
    ) -> CLIExecution {
        let renderingContext = context ?? self.context
        let message =
            renderingContext.configuration.outputFormat == .terminal
            ? error.presentation.render(
                showDiagnostics:
                    renderingContext.configuration.verbosity == .verbose
            )
            : error.errorDescription ?? "Owly could not complete the command."

        return render(
            OutputDocument(
                status: .failure,
                message: message,
                fields: ["exitCode": String(error.exitCode.rawValue)]
            ),
            exitCode: error.exitCode,
            context: renderingContext
        )
    }

    private func render(
        _ document: OutputDocument,
        exitCode: CLIExitCode,
        context: CLIContext
    ) -> CLIExecution {
        do {
            return CLIExecution(
                exitCode: exitCode,
                output: try context.outputWriter.render(document)
            )
        } catch {
            return CLIExecution(
                exitCode: .software,
                output: CLIError.outputEncodingFailed.errorDescription
                    ?? "Owly could not encode the requested output."
            )
        }
    }

    private static func emit(_ execution: CLIExecution) {
        let text =
            execution.output.hasSuffix("\n")
            ? execution.output
            : execution.output + "\n"
        let handle =
            execution.exitCode.isSuccess
            ? FileHandle.standardOutput
            : FileHandle.standardError
        try? handle.write(contentsOf: Data(text.utf8))
    }
}
