import ArgumentParser
import Foundation
import StorageCore

/// Displays application-level storage attribution from one completed analysis.
struct ApplicationsCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "applications",
        abstract: "Group analyzed storage by its rule-authored application.",
        usage: "owly applications [<application>] [options]",
        discussion: CLIHelp.discussion(
            description:
                "Builds a read-only application breakdown from one completed analysis. "
                + "Supply an application name to inspect its categories and matched rules.",
            examples: [
                "owly applications",
                "owly applications chrome",
                "owly applications docker --verbose",
                "owly applications --json --pretty",
            ],
            output:
                "Prints application totals, recoverable storage, recommendation buckets, "
                + "coverage, categories, and rule-backed explanations."
        )
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    @Argument(help: "Optional case-insensitive application name or identifier.")
    var application: String?

    var frameworkCommandName: String {
        "applications"
    }

    mutating func validate() throws {
        if application?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            throw ValidationError("The application lookup cannot be empty.")
        }
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let progressWriter = context.progressWriter
        let progressHandler: ScannerProgressHandler?
        if shouldShowProgress(in: context) {
            progressHandler = { progress in
                progressWriter.update(progress)
            }
        } else {
            progressHandler = nil
        }
        defer { progressWriter.finish() }

        let analysis: StorageAnalysis
        do {
            analysis = try await context.engine.analyze(
                path: context.currentDirectory,
                progress: progressHandler
            )
        } catch let error as StorageEngineError {
            throw CLIError.engine(error)
        } catch {
            throw CLIError.internalFailure
        }

        let report = StorageAttributionEngine().attribute(analysis)
        let output = ApplicationsOutputBuilder().build(
            from: report,
            query: application
        )
        return OutputDocument(
            status: .success,
            message: ApplicationsTerminalFormatter().render(
                output,
                verbosity: context.configuration.verbosity,
                explanations: explanations(for: output, analysis: analysis)
            ),
            fields: [
                "command": frameworkCommandName,
                "schemaVersion": String(output.schemaVersion),
            ],
            payload: .applications(output)
        )
    }

    private func shouldShowProgress(in context: CLIContext) -> Bool {
        context.configuration.outputFormat == .terminal
            && context.configuration.verbosity != .quiet
    }

    private func explanations(
        for output: ApplicationsCommandOutput,
        analysis: StorageAnalysis
    ) -> [RecommendationExplanation] {
        guard output.query != nil, let selected = output.applications.first else {
            return []
        }

        var seenRules: Set<String> = []
        return ExplanationBuilder().buildAll(from: analysis).filter { explanation in
            guard
                explanation.application == selected.name,
                let identifier = explanation.matchedRuleIdentifier,
                seenRules.insert(identifier).inserted
            else {
                return false
            }
            return true
        }.sorted {
            ($0.matchedRuleIdentifier ?? "") < ($1.matchedRuleIdentifier ?? "")
        }
    }
}
