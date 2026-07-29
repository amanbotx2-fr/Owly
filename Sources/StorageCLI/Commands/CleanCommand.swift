import ArgumentParser
import StorageCore

/// Plans safe cleanup and applies it only after explicit authorization and revalidation.
struct CleanCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "clean",
        abstract: "Plan safe cleanup or apply it after mandatory revalidation.",
        usage: "owly clean [--dry-run | --apply] [options]",
        discussion: CLIHelp.discussion(
            description:
                "Builds a cleanup plan containing only 'Safe to clean' recommendations. "
                + "Dry-run is the default. '--apply' reanalyzes every item before deletion.",
            examples: [
                "owly clean",
                "owly clean --dry-run",
                "owly clean --json --pretty",
                "owly clean --apply --verbose",
            ],
            output:
                "Dry-run prints planned items and estimated recovery. Apply mode reports "
                + "deleted, skipped, and failed items individually."
        )
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    @Flag(name: .long, help: "Plan cleanup without removing anything.")
    var dryRun = false

    @Flag(name: .long, help: "Revalidate and remove qualifying planned items.")
    var apply = false

    @Option(name: .long, help: "Select the safe cleanup recommendation policy.")
    var recommendation: CleanRecommendationSelection = .safe

    var frameworkCommandName: String {
        "clean"
    }

    mutating func validate() throws {
        if dryRun && apply {
            throw ValidationError("--dry-run and --apply cannot be used together.")
        }
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let mode = apply ? CleanMode.apply : .dryRun
        let progressWriter = context.progressWriter
        let progressHandler = makeProgressHandler(
            context: context,
            progressWriter: progressWriter
        )

        defer {
            progressWriter.finish()
        }

        let initialAnalysis = try await analyze(
            context: context,
            progress: progressHandler
        )
        let planner = CleanupPlanner()
        let plan = planner.plan(
            from: initialAnalysis,
            isDryRun: mode == .dryRun
        )
        let execution = try await execute(
            mode: mode,
            plan: plan,
            planner: planner,
            context: context,
            progress: progressHandler
        )

        let output = CleanOutputBuilder().build(
            mode: mode,
            analysis: initialAnalysis,
            recommendation: recommendation,
            plan: plan,
            execution: execution
        )
        return OutputDocument(
            status: .success,
            message: CleanTerminalFormatter().render(
                output,
                verbosity: context.configuration.verbosity
            ),
            fields: [
                "command": frameworkCommandName,
                "schemaVersion": String(output.schemaVersion),
            ],
            payload: .clean(output)
        )
    }

    private func execute(
        mode: CleanMode,
        plan: CleanupPlan,
        planner: CleanupPlanner,
        context: CLIContext,
        progress: ScannerProgressHandler?
    ) async throws -> CleanExecutionOutput? {
        guard mode == .apply else {
            return nil
        }

        let refreshedAnalysis = try await analyze(
            context: context,
            progress: progress
        )
        return await CleanupExecutor(
            fileSystem: context.cleanupFileSystem,
            planner: planner
        ).execute(
            plan: plan,
            refreshedAnalysis: refreshedAnalysis
        )
    }

    private func analyze(
        context: CLIContext,
        progress: ScannerProgressHandler?
    ) async throws -> StorageAnalysis {
        do {
            return try await context.engine.analyze(
                path: context.currentDirectory,
                progress: progress
            )
        } catch let error as StorageEngineError {
            throw CLIError.engine(error)
        } catch {
            throw CLIError.internalFailure
        }
    }

    private func makeProgressHandler(
        context: CLIContext,
        progressWriter: any ScanProgressWriter
    ) -> ScannerProgressHandler? {
        guard
            context.configuration.outputFormat == .terminal,
            context.configuration.verbosity != .quiet
        else {
            return nil
        }
        return { progress in
            progressWriter.update(progress)
        }
    }
}

extension CleanRecommendationSelection: ExpressibleByArgument {}
