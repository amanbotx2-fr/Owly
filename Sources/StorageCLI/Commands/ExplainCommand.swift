import ArgumentParser
import Foundation
import StorageCore

/// Explains the existing storage classification for one requested path.
struct ExplainCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "explain",
        abstract: "Explain how Owly classified a path."
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    @Argument(help: "The file or directory classification to explain.")
    var path: String

    var frameworkCommandName: String {
        "explain"
    }

    mutating func validate() throws {
        if path.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw ValidationError("The Explain path cannot be empty.")
        }
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let progressWriter = context.progressWriter
        let progressHandler: ScannerProgressHandler?
        let shouldShowProgress =
            context.configuration.outputFormat == .terminal
            && context.configuration.verbosity != .quiet
        if shouldShowProgress {
            progressHandler = { progress in
                progressWriter.update(progress)
            }
        } else {
            progressHandler = nil
        }

        defer {
            progressWriter.finish()
        }

        let analysis: StorageAnalysis
        do {
            analysis = try await context.engine.analyze(
                path: resolvedURL(in: context),
                progress: progressHandler
            )
        } catch let error as StorageEngineError {
            throw CLIError.engine(error)
        } catch {
            throw CLIError.internalFailure
        }

        let output = ExplainOutputBuilder().build(from: analysis)
        let message = ExplainTerminalFormatter().render(
            output,
            verbosity: context.configuration.verbosity
        )

        return OutputDocument(
            status: .success,
            message: message,
            fields: [
                "command": frameworkCommandName,
                "schemaVersion": String(output.schemaVersion),
            ],
            payload: .explain(output)
        )
    }

    private func resolvedURL(in context: CLIContext) -> URL {
        URL(
            fileURLWithPath: path,
            relativeTo: context.currentDirectory
        ).standardizedFileURL
    }
}
