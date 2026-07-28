import ArgumentParser

/// Registers the future configuration workflow without persistence.
struct ConfigCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "config",
        abstract: "Inspect Owly command configuration."
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    var frameworkCommandName: String {
        "config"
    }
}
