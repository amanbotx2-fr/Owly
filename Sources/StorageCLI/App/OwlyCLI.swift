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
}

extension ContextualCommand {
    func execute(in context: CLIContext) async throws -> OutputDocument {
        OutputDocument(
            status: .success,
            message: "The \(frameworkCommandName) command is registered.",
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
    /// The semantic version exposed by the Phase 7 command framework.
    public static let version = "0.1.0"

    private let context: CLIContext

    /// Creates an application runner with an immutable shared context.
    public init(context: CLIContext = CLIContext()) {
        self.context = context
    }

    /// Parses and executes command arguments without terminating the current process.
    public func run(arguments: [String]) async -> CLIExecution {
        do {
            let parsedCommand = try OwlyCommand.parseAsRoot(arguments)

            guard let command = parsedCommand as? any ContextualCommand else {
                return renderHelp(for: arguments)
            }

            let configuration = command.globalOptions.configuration(
                overriding: context.configuration
            )
            let commandContext = context.replacingConfiguration(configuration)
            return await execute(command, in: commandContext)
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

    /// Parses process arguments, writes one rendered response, and exits deterministically.
    public static func main() async {
        let execution = await OwlyCLI().run(
            arguments: Array(CommandLine.arguments.dropFirst())
        )
        emit(execution)
        Darwin.exit(execution.exitCode.rawValue)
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
        render(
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
        do {
            return render(
                try await command.execute(in: context),
                exitCode: .success,
                context: context
            )
        } catch let error as CLIError {
            return render(error: error, context: context)
        } catch let error as StorageEngineError {
            return render(error: .engine(error), context: context)
        } catch {
            return render(error: .internalFailure, context: context)
        }
    }

    private func render(
        error: CLIError,
        context: CLIContext? = nil
    ) -> CLIExecution {
        render(
            OutputDocument(
                status: .failure,
                message: error.errorDescription ?? "Owly could not complete the command.",
                fields: ["exitCode": String(error.exitCode.rawValue)]
            ),
            exitCode: error.exitCode,
            context: context ?? self.context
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
