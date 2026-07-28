import ArgumentParser

/// Displays the CLI framework version without invoking StorageCore analysis.
struct VersionCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "version",
        abstract: "Display the Owly CLI version."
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
