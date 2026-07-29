import ArgumentParser
import StorageCore

struct OwlyCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "owly",
        abstract: "\(OwlyCore.productName) is a macOS storage intelligence CLI.",
        version: OwlyCLI.version,
        subcommands: [
            ScanCommand.self,
            DoctorCommand.self,
            ExplainCommand.self,
            SearchCommand.self,
            RulesCommand.self,
            CleanCommand.self,
            ReportCommand.self,
            ConfigCommand.self,
            VersionCommand.self,
        ]
    )

    static func helpMessage(forCommandNamed name: String) -> String? {
        switch name {
        case "scan":
            helpMessage(for: ScanCommand.self)
        case "doctor":
            helpMessage(for: DoctorCommand.self)
        case "explain":
            helpMessage(for: ExplainCommand.self)
        case "search":
            helpMessage(for: SearchCommand.self)
        case "rules":
            helpMessage(for: RulesCommand.self)
        case "clean":
            helpMessage(for: CleanCommand.self)
        case "report":
            helpMessage(for: ReportCommand.self)
        case "config":
            helpMessage(for: ConfigCommand.self)
        case "version":
            helpMessage(for: VersionCommand.self)
        default:
            nil
        }
    }
}
