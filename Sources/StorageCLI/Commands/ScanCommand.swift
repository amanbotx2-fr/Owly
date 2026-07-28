import ArgumentParser

/// Registers the future filesystem scan workflow.
struct ScanCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "scan",
        abstract: "Inspect storage rooted at a path."
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    @Option(name: .long, help: "Select the path that a future scan will inspect.")
    var path: String?

    var frameworkCommandName: String {
        "scan"
    }
}
