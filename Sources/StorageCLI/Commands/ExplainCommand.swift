import ArgumentParser
import Foundation
import StorageCore

/// Explains the existing storage classification for one requested path.
struct ExplainCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "explain",
        abstract: "Explain why Owly classified one requested path.",
        usage: "owly explain <path> [options]",
        discussion: CLIHelp.discussion(
            description:
                "Analyzes the requested path and presents only its existing classification, "
                + "ownership, safety, risk, recommendation, and rule provenance.",
            examples: [
                "owly explain ~/Library/Caches",
                "owly explain ~/Library/Developer/Xcode --verbose",
                "owly explain ~/Downloads --json --pretty",
            ],
            output:
                "Prints a concise classification explanation. Unknown paths are explained "
                + "without inventing ownership or cleanup guidance."
        )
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
            analysis = try await context.analyze(
                path: resolvedURL(in: context),
                progress: progressHandler
            )
        } catch let error as StorageEngineError {
            throw CLIError.engine(error)
        } catch {
            throw CLIError.internalFailure
        }

        let output = ExplainOutputBuilder().build(from: analysis)
        let message = terminalMessage(
            output: output,
            analysis: analysis,
            context: context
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

    private func terminalMessage(
        output: ExplainCommandOutput,
        analysis: StorageAnalysis,
        context: CLIContext
    ) -> String {
        let verbosity: Verbosity =
            context.configuration.verbosity == .normal
                && context.persistentConfiguration.configuration.explain.verbose
            ? .verbose
            : context.configuration.verbosity
        guard
            context.configuration.outputFormat == .terminal,
            context.configuration.verbosity != .quiet
        else {
            return ExplainTerminalFormatter().render(
                output,
                verbosity: verbosity
            )
        }

        let explanation = ExplanationBuilder()
            .buildRequestedExplanation(from: analysis)
        return ExplanationFormatter().render(
            explanation,
            verbosity: verbosity
        )
    }

    private func resolvedURL(in context: CLIContext) -> URL {
        URL(
            fileURLWithPath: path,
            relativeTo: context.currentDirectory
        ).standardizedFileURL
    }
}
