import ArgumentParser

/// Registers the future storage knowledge search workflow.
struct SearchCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "search",
        abstract: "Search known storage applications and technologies."
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    @Argument(help: "The keyword a future search will query.")
    var keyword: String

    var frameworkCommandName: String {
        "search"
    }
}
