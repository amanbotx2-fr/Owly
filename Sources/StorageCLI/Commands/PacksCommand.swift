import ArgumentParser
import StorageCore

/// Lists installed Rule Packs and their cached startup status.
struct PacksCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "packs",
        abstract: "Inspect installed, versioned Rule Packs.",
        usage: "owly packs [options]",
        discussion: CLIHelp.discussion(
            description:
                "Shows curated Rule Packs discovered at startup, their versions, active rule "
                + "counts, compatibility, and isolated validation diagnostics.",
            examples: [
                "owly packs",
                "owly packs --verbose",
                "owly packs --json --pretty",
            ],
            output:
                "Prints installed pack metadata without scanning storage. JSON output uses the "
                + "stable packs schema version 1."
        )
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    var frameworkCommandName: String {
        "packs"
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let runtimeReport = try context.engine.ruleRuntimeReport()
        let report =
            runtimeReport.packReport
            ?? PackRuntimeReport(
                packsDirectory: PackLoader.defaultDirectory(
                    homeDirectory: context.homeDirectory
                ).path,
                currentOwlyVersion: OwlyCore.version,
                packs: []
            )
        let output = PackOutputBuilder().build(from: report)
        return OutputDocument(
            status: .success,
            message: PackFormatter().render(
                output,
                verbose: context.configuration.verbosity == .verbose
            ),
            fields: ["command": frameworkCommandName],
            payload: .packs(output)
        )
    }
}
