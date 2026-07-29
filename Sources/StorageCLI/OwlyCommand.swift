import ArgumentParser
import StorageCore

struct OwlyCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "owly",
        abstract:
            "\(OwlyCore.productName) explains storage usage and identifies safe recovery opportunities.",
        usage: "owly <subcommand> [options]",
        discussion: CLIHelp.discussion(
            description:
                "Analyze macOS storage through deterministic, read-only intelligence. "
                + "Cleanup remains a dry run unless '--apply' is supplied explicitly. "
                + "Set OWLY_LOG_LEVEL to error, warning, info, debug, or trace for diagnostics.",
            examples: [
                "owly scan ~",
                "owly doctor ~/Library",
                "owly search xcode --risk review",
                "owly clean --dry-run",
                "owly report --markdown",
            ],
            output:
                "Human-readable terminal output by default. Commands that support '--json' "
                + "emit stable versioned JSON."
        ),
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
