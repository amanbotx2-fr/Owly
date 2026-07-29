import ArgumentParser

/// Registers the future rule-listing workflow.
struct RulesCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "rules",
        abstract: "Inspect the registered storage-rule command surface.",
        usage: "owly rules [options]",
        discussion: CLIHelp.discussion(
            description:
                "Confirms that Owly's rule workflow is registered. Rule inspection behavior "
                + "is intentionally outside the current command implementation.",
            examples: [
                "owly rules",
                "owly rules --no-color",
                "owly rules --json --pretty",
            ],
            output:
                "Prints a deterministic command-registration confirmation."
        )
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    var frameworkCommandName: String {
        "rules"
    }
}
