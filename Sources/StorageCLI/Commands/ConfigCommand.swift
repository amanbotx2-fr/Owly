import ArgumentParser
import Foundation

/// Groups persistent configuration inspection and editing operations.
struct ConfigCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "config",
        abstract: "Inspect and manage Owly's persistent configuration.",
        usage: "owly config <subcommand> [options]",
        discussion: CLIHelp.discussion(
            description:
                "Manages the optional XDG-compatible configuration file. Changes take effect "
                + "the next time Owly starts.",
            examples: [
                "owly config show",
                "owly config set theme dark",
                "owly config get report.html.theme",
                "owly config validate",
                "owly config reset",
            ],
            output: "Prints deterministic configuration values, diagnostics, or mutation results."
        ),
        subcommands: [
            ConfigShowCommand.self,
            ConfigPathCommand.self,
            ConfigEditCommand.self,
            ConfigValidateCommand.self,
            ConfigResetCommand.self,
            ConfigGetCommand.self,
            ConfigSetCommand.self,
            ConfigUnsetCommand.self,
        ],
        defaultSubcommand: ConfigShowCommand.self
    )
}

protocol ConfigurationCommand: ContextualCommand {}

private struct ConfigShowCommand: ConfigurationCommand {
    static let configuration = CommandConfiguration(
        commandName: "show",
        abstract: "Show the immutable effective startup configuration."
    )

    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "config show" }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let state = context.persistentConfiguration
        return OutputDocument(
            status: .success,
            message: ConfigurationFormatter().show(state, homeDirectory: context.homeDirectory),
            fields: effectiveFields(state.configuration).merging(
                ["command": frameworkCommandName, "path": state.fileURL.path],
                uniquingKeysWith: { _, new in new }
            )
        )
    }
}

private struct ConfigPathCommand: ConfigurationCommand {
    static let configuration = CommandConfiguration(
        commandName: "path",
        abstract: "Print the persistent configuration file path."
    )

    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "config path" }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        OutputDocument(
            status: .success,
            message: context.persistentConfiguration.fileURL.path,
            fields: [
                "command": frameworkCommandName,
                "path": context.persistentConfiguration.fileURL.path,
            ]
        )
    }
}

private struct ConfigValidateCommand: ConfigurationCommand {
    static let configuration = CommandConfiguration(
        commandName: "validate",
        abstract: "Validate configuration without running storage analysis."
    )

    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "config validate" }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let state = context.persistentConfiguration
        return OutputDocument(
            status: state.isValid ? .success : .failure,
            message: ConfigurationFormatter().validation(
                state,
                homeDirectory: context.homeDirectory
            ),
            fields: [
                "command": frameworkCommandName,
                "errors": String(state.errors.count),
                "warnings": String(state.warnings.count),
                "valid": String(state.isValid),
            ]
        )
    }

    func exitCode(for document: OutputDocument) -> CLIExitCode {
        document.status == .success ? .success : .usage
    }
}

private struct ConfigGetCommand: ConfigurationCommand {
    static let configuration = CommandConfiguration(
        commandName: "get",
        abstract: "Print one effective configuration value."
    )

    @Argument(help: "A dotted configuration key, such as report.html.theme.")
    var key: String

    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "config get" }

    mutating func validate() throws {
        guard ConfigurationDefaults.keyOrder.contains(key) else {
            throw ValidationError("Unknown configuration key '\(key)'.")
        }
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let value = effectiveFields(context.persistentConfiguration.configuration)[key] ?? ""
        return OutputDocument(
            status: .success,
            message: value,
            fields: ["command": frameworkCommandName, "key": key, "value": value]
        )
    }
}

private struct ConfigSetCommand: ConfigurationCommand {
    static let configuration = CommandConfiguration(
        commandName: "set",
        abstract: "Set one persistent configuration value."
    )

    @Argument(help: "A supported dotted configuration key.") var key: String
    @Argument(help: "The new value.") var value: String
    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "config set" }

    mutating func validate() throws {
        guard ConfigurationDefaults.keyOrder.contains(key) else {
            throw ValidationError("Unknown configuration key '\(key)'.")
        }
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        try requireEditableState(context)
        let validator = ConfigurationValidator()
        guard let scalar = validator.scalar(for: key, value: value) else {
            throw CLIError.invalidConfiguration(message: "Unsupported value for '\(key)'.")
        }
        let document = context.persistentConfiguration.document.setting(scalar, for: key)
        let result = validator.validate(document)
        guard result.diagnostics.filter({ $0.severity == .error && $0.key == key }).isEmpty else {
            throw CLIError.invalidConfiguration(
                message: result.diagnostics.first { $0.severity == .error && $0.key == key }?
                    .message
                    ?? "Invalid value for '\(key)'."
            )
        }
        try write(document, context: context)
        return mutationDocument(action: "Set", key: key, value: scalar.displayValue)
    }
}

private struct ConfigUnsetCommand: ConfigurationCommand {
    static let configuration = CommandConfiguration(
        commandName: "unset",
        abstract: "Remove one file value so lower-precedence defaults can apply."
    )

    @Argument(help: "A supported dotted configuration key.") var key: String
    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "config unset" }

    mutating func validate() throws {
        guard ConfigurationDefaults.keyOrder.contains(key) else {
            throw ValidationError("Unknown configuration key '\(key)'.")
        }
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        try requireEditableState(context)
        try write(context.persistentConfiguration.document.unsetting(key), context: context)
        return mutationDocument(action: "Unset", key: key, value: nil)
    }
}

private struct ConfigResetCommand: ConfigurationCommand {
    static let configuration = CommandConfiguration(
        commandName: "reset",
        abstract: "Remove the configuration file and restore built-in defaults."
    )

    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "config reset" }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        do {
            try context.configurationStore.reset(at: context.persistentConfiguration.fileURL)
        } catch let error as ConfigurationStoreError {
            throw CLIError.persistentConfiguration(error)
        } catch {
            throw CLIError.persistentConfiguration(
                .resetFailed(context.persistentConfiguration.fileURL.path)
            )
        }
        return OutputDocument(
            status: .success,
            message: TerminalLayout.document(
                title: "Configuration",
                lead: "✓ Configuration reset",
                sections: [
                    TerminalLayout.section("Next Start", rows: [("Source", "Built-in defaults")])
                ]
            ),
            fields: ["command": frameworkCommandName, "status": "reset"]
        )
    }
}

private struct ConfigEditCommand: ConfigurationCommand {
    static let configuration = CommandConfiguration(
        commandName: "edit",
        abstract: "Open the configuration file in the default macOS editor."
    )

    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "config edit" }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let state = context.persistentConfiguration
        if !state.fileExists {
            try write(ConfigurationDefaults.document, context: context)
        }
        guard await context.configurationEditor.open(state.fileURL) else {
            throw CLIError.persistentConfiguration(.writeFailed(state.fileURL.path))
        }
        return OutputDocument(
            status: .success,
            message: TerminalLayout.document(
                title: "Configuration",
                lead: "✓ Configuration opened",
                sections: [TerminalLayout.section("File", rows: [("Path", state.fileURL.path)])]
            ),
            fields: ["command": frameworkCommandName, "path": state.fileURL.path]
        )
    }
}

private func effectiveFields(_ configuration: OwlyConfiguration) -> [String: String] {
    [
        "theme": configuration.theme.rawValue,
        "report.default": configuration.report.defaultFormat.rawValue,
        "report.html.theme": configuration.report.html.theme.rawValue,
        "report.html.open": String(configuration.report.html.open),
        "output.color": configuration.output.color.rawValue,
        "output.progress": String(configuration.output.progress),
        "output.unicode": String(configuration.output.unicode),
        "output.timestamps": String(configuration.output.timestamps),
        "logging.level": configuration.logging.level.rawValue,
        "analytics.enabled": String(configuration.analytics.enabled),
        "analytics.applicationLimit": String(configuration.analytics.applicationLimit),
        "explain.verbose": String(configuration.explain.verbose),
        "packs.enabled": String(configuration.ruleSources.packsEnabled),
        "customRules.enabled": String(configuration.ruleSources.customRulesEnabled),
        "validation.strict": String(configuration.ruleSources.strictValidation),
    ]
}

private func requireEditableState(_ context: CLIContext) throws {
    guard context.persistentConfiguration.isValid else {
        throw CLIError.invalidConfiguration(
            message:
                "Fix configuration errors with 'owly config edit' before changing individual values."
        )
    }
}

private func write(_ document: ConfigurationDocument, context: CLIContext) throws {
    do {
        try context.configurationStore.write(document, to: context.persistentConfiguration.fileURL)
    } catch let error as ConfigurationStoreError {
        throw CLIError.persistentConfiguration(error)
    } catch {
        throw CLIError.persistentConfiguration(
            .writeFailed(context.persistentConfiguration.fileURL.path)
        )
    }
}

private func mutationDocument(action: String, key: String, value: String?) -> OutputDocument {
    var rows = [("Key", key)]
    if let value {
        rows.append(("Value", value))
    }
    rows.append(("Effective", "Next Owly invocation"))
    return OutputDocument(
        status: .success,
        message: TerminalLayout.document(
            title: "Configuration",
            lead: "✓ \(action)",
            sections: [TerminalLayout.section("Change", rows: rows)]
        ),
        fields: [
            "action": action.lowercased(),
            "command": "config \(action.lowercased())",
            "key": key,
            "value": value ?? "",
        ]
    )
}
