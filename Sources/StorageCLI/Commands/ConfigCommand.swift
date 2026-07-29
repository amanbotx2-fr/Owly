import ArgumentParser

/// Registers the future configuration workflow without persistence.
struct ConfigCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "config",
        abstract: "Inspect the registered configuration command surface.",
        usage: "owly config [options]",
        discussion: CLIHelp.discussion(
            description:
                "Confirms that Owly's configuration workflow is registered. Configuration "
                + "persistence is intentionally not performed by this command.",
            examples: [
                "owly config",
                "owly config --verbose",
                "owly config --json --pretty",
            ],
            output:
                "Prints a deterministic command-registration confirmation."
        )
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    var frameworkCommandName: String {
        "config"
    }
}
