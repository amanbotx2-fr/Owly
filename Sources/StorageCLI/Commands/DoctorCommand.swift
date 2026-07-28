import ArgumentParser

/// Registers the future storage health workflow.
struct DoctorCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "doctor",
        abstract: "Analyze storage health and recommendations."
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    var frameworkCommandName: String {
        "doctor"
    }
}
