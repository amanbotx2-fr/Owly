import ArgumentParser
import Foundation
import StorageCore

/// Runs a complete storage analysis through the StorageEngine façade.
struct ScanCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "scan",
        abstract: "Analyze storage usage, classifications, risks, and recovery opportunities.",
        usage: """
            owly scan [<path>] [options]
            owly scan --path <path> [options]
            """,
        discussion: CLIHelp.discussion(
            description:
                "Runs Owly's complete deterministic analysis for a file or directory. "
                + "The current directory is used when no path is supplied.",
            examples: [
                "owly scan ~",
                "owly scan ~/Downloads",
                "owly scan --json",
                "owly scan ~/Library --verbose --no-color",
            ],
            output:
                "Prints storage totals, analyzed nodes, recovery opportunities, "
                + "recommendation counts, highest risk, and elapsed time."
        )
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    @Argument(help: "The file or directory to analyze. Defaults to the current directory.")
    var path: String?

    @Option(
        name: .customLong("path"),
        help: "Select the analysis path. Retained for compatibility with earlier releases."
    )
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
            analysis = try await context.analyze(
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
        let scanMessage = ScanTerminalFormatter().render(
            output,
            verbosity: context.configuration.verbosity
        )
        let message = terminalMessage(
            scanMessage,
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
            payload: .scan(output)
        )
    }

    private func terminalMessage(
        _ scanMessage: String,
        analysis: StorageAnalysis,
        context: CLIContext
    ) -> String {
        guard
            context.configuration.outputFormat == .terminal,
            context.configuration.verbosity != .quiet
        else {
            return scanMessage
        }

        let persistent = context.persistentConfiguration.configuration
        let analytics = StorageAnalyticsBuilder(
            topApplicationLimit: persistent.analytics.applicationLimit
        ).build(from: analysis)
        var sections = [scanMessage]
        if !analysis.scanResult.diagnostics.isEmpty {
            sections.append(
                ScanWarningFormatter().render(
                    analysis.scanResult.diagnostics,
                    verbosity: context.configuration.verbosity
                )
            )
        }
        if context.configuration.verbosity == .verbose {
            let explanations = ExplanationBuilder().buildAll(from: analysis)
            sections.append(
                ExplanationFormatter().renderForScan(explanations)
            )
        }
        if persistent.analytics.enabled {
            sections.append(AnalyticsFormatter().render(analytics))
        }
        sections.append(
            AttributionSummaryFormatter().render(
                StorageAttributionEngine().attribute(analysis)
            )
        )
        return sections.joined(separator: "\n\n")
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
