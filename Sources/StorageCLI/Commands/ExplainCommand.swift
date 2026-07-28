import ArgumentParser

/// Registers the future path explanation workflow.
struct ExplainCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "explain",
        abstract: "Explain a known file or folder."
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    @Argument(help: "The path a future explanation will describe.")
    var path: String

    var frameworkCommandName: String {
        "explain"
    }
}
