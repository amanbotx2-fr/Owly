import ArgumentParser

/// Registers the future rule-listing workflow.
struct RulesCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "rules",
        abstract: "List supported storage knowledge rules."
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    var frameworkCommandName: String {
        "rules"
    }
}
