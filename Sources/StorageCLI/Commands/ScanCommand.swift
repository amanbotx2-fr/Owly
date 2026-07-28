import ArgumentParser
import Foundation
import StorageCore

/// Runs a complete storage analysis through the StorageEngine façade.
struct ScanCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "scan",
        abstract: "Inspect storage rooted at a path."
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    @Argument(help: "The file or directory to analyze. Defaults to the current directory.")
    var path: String?

    @Option(name: .customLong("path"), help: "Select the analysis path.")
    var pathOption: String?

    var frameworkCommandName: String {
        "scan"
    }

    mutating func validate() throws {
        if path != nil, pathOption != nil {
            throw ValidationError("Specify a scan path either positionally or with --path.")
        }

        let selectedPath = path ?? pathOption
        if selectedPath?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            throw ValidationError("The scan path cannot be empty.")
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
        let output = ScanOutputBuilder().build(
            from: analysis,
            analysisDuration: duration
        )
        let message = ScanTerminalFormatter().render(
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
            payload: .scan(output)
        )
    }

    private func resolvedURL(in context: CLIContext) -> URL {
        guard let selectedPath = path ?? pathOption else {
            return context.currentDirectory
        }
        return URL(
            fileURLWithPath: selectedPath,
            relativeTo: context.currentDirectory
        ).standardizedFileURL
    }
}
