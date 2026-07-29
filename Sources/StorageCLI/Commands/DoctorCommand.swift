import ArgumentParser
import Foundation
import StorageCore

/// Produces an aggregate storage-health report through the StorageEngine façade.
struct DoctorCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "doctor",
        abstract: "Summarize storage health using an existing Owly analysis.",
        usage: "owly doctor [<path>] [options]",
        discussion: CLIHelp.discussion(
            description:
                "Interprets a complete storage analysis as a deterministic health report. "
                + "The current directory is used when no path is supplied.",
            examples: [
                "owly doctor",
                "owly doctor ~",
                "owly doctor ~/Library --verbose",
                "owly doctor --json --pretty",
            ],
            output:
                "Prints health status and score, storage and risk summaries, "
                + "recommendation totals, and actionable warnings."
        )
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    @Argument(help: "The file or directory to diagnose. Defaults to the current directory.")
    var path: String?

    var frameworkCommandName: String {
        "doctor"
    }

    mutating func validate() throws {
        if path?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            throw ValidationError("The Doctor path cannot be empty.")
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
        let startedAt = context.currentDate()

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

        let duration = max(0, context.currentDate().timeIntervalSince(startedAt))
        let output = DoctorOutputBuilder().build(
            from: analysis,
            analysisDuration: duration
        )
        let message = DoctorTerminalFormatter().render(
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
            payload: .doctor(output)
        )
    }

    private func resolvedURL(in context: CLIContext) -> URL {
        guard let path else {
            return context.currentDirectory
        }
        return URL(
            fileURLWithPath: path,
            relativeTo: context.currentDirectory
        ).standardizedFileURL
    }
}
