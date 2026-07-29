import ArgumentParser

/// Displays the CLI framework version without invoking StorageCore analysis.
struct VersionCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "version",
        abstract: "Display the installed Owly CLI version.",
        usage: "owly version [options]",
        discussion: CLIHelp.discussion(
            description:
                "Prints the semantic version of the current Owly executable without "
                + "performing storage analysis.",
            examples: [
                "owly version",
                "owly version --json",
                "owly --version",
            ],
            output:
                "Prints the installed semantic version in terminal or deterministic JSON form.",
            exitCodes: [
                .success,
                .usage,
                .software,
            ]
        )
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    var frameworkCommandName: String {
        "version"
    }

    func execute(in _: CLIContext) async throws -> OutputDocument {
        OutputDocument(
            status: .success,
            message: "Owly \(OwlyCLI.version)",
            fields: [
                "command": frameworkCommandName,
                "version": OwlyCLI.version,
            ]
        )
    }
}
