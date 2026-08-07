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
            ApplicationsCommand.self,
            RulesCommand.self,
            PacksCommand.self,
            ValidateRulesCommand.self,
            CleanCommand.self,
            ReportCommand.self,
            ConfigCommand.self,
            VersionCommand.self,
            AuthorCommand.self,
        ]
    )

    static func helpMessage(forCommandNamed name: String) -> String? {
        let builders: [String: () -> String] = [
            "scan": { helpMessage(for: ScanCommand.self) },
            "doctor": { helpMessage(for: DoctorCommand.self) },
            "explain": { helpMessage(for: ExplainCommand.self) },
            "search": { helpMessage(for: SearchCommand.self) },
            "applications": { helpMessage(for: ApplicationsCommand.self) },
            "rules": { helpMessage(for: RulesCommand.self) },
            "packs": { helpMessage(for: PacksCommand.self) },
            "validate-rules": { helpMessage(for: ValidateRulesCommand.self) },
            "clean": { helpMessage(for: CleanCommand.self) },
            "report": { helpMessage(for: ReportCommand.self) },
            "config": { helpMessage(for: ConfigCommand.self) },
            "version": { helpMessage(for: VersionCommand.self) },
            "author": { helpMessage(for: AuthorCommand.self) },
        ]
        return builders[name]?()
    }
}
