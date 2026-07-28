import ArgumentParser

/// Registers the future explicit cleanup workflow without performing cleanup.
struct CleanCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "clean",
        abstract: "Prepare an explicit, user-controlled cleanup workflow."
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    @Flag(name: .long, help: "Request a future cleanup dry run.")
    var dryRun = false

    @Flag(name: .long, help: "Request a future interactive cleanup session.")
    var interactive = false

    var frameworkCommandName: String {
        "clean"
    }
}
