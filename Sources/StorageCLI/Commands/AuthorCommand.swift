import ArgumentParser
import Foundation
import StorageCore

/// Developer-only namespace for deterministic Rule Pack authoring workflows.
struct AuthorCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "author",
        abstract: "Create, validate, and debug deterministic Rule Packs.",
        usage: "owly author <subcommand> [options]",
        discussion: CLIHelp.discussion(
            description:
                "Generates versioned starter artifacts and previews Rule Pack behavior through "
                + "Owly's production validation, matching, precedence, intelligence, and "
                + "explainability components.",
            examples: [
                "owly author rule-template",
                "owly author manifest-template --json --pretty",
                "owly author create-pack ./owly-rules-example --dry-run",
                "owly author validate-pack ./owly-rules-example --dry-run",
                "owly author explain-rule ./owly-rules-example '~/Library/Caches/example/'",
            ],
            output:
                "Human-readable authoring results by default. '--json' uses the independent "
                + "Rule Authoring Toolkit schema version 1."
        ),
        shouldDisplay: false,
        subcommands: [
            RuleTemplateCommand.self,
            ManifestTemplateCommand.self,
            CreatePackCommand.self,
            ValidatePackCommand.self,
            ExplainRuleCommand.self,
        ]
    )
}

private struct RuleTemplateCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "rule-template",
        abstract: "Generate a complete Rule schema v2 JSON document."
    )

    @Option(name: .long, help: "Stable identifier used by the generated example.")
    var identifier = "example-app-cache"

    @Option(name: .long, help: "Application name used by the generated example.")
    var application = "Example Application"

    @Option(name: .long, help: "Write to a new file instead of standard output.")
    var file: String?

    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "author rule-template" }

    mutating func validate() throws {
        try validateNonempty(identifier, label: "identifier")
        try validateNonempty(application, label: "application")
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let content = RuleAuthoringTemplates().rule(
            identifier: identifier,
            application: application
        )
        return try templateDocument(
            action: "rule-template",
            defaultPath: "example-rule.json",
            content: content,
            file: file,
            context: context
        )
    }
}

private struct ManifestTemplateCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "manifest-template",
        abstract: "Generate a complete Rule Pack manifest schema v1 document."
    )

    @Option(name: .long, help: "Globally unique Rule Pack identifier.")
    var identifier = "owly-rules-example"

    @Option(name: .long, help: "Human-readable Rule Pack name.")
    var name = "Example Rule Pack"

    @Option(name: .long, help: "Write to a new file instead of standard output.")
    var file: String?

    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "author manifest-template" }

    mutating func validate() throws {
        try validateNonempty(identifier, label: "identifier")
        try validateNonempty(name, label: "name")
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let content = RuleAuthoringTemplates().manifest(
            identifier: identifier,
            name: name
        )
        return try templateDocument(
            action: "manifest-template",
            defaultPath: "manifest.json",
            content: content,
            file: file,
            context: context
        )
    }
}

private struct CreatePackCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "create-pack",
        abstract: "Create a complete Rule Pack starter directory."
    )

    @Argument(help: "New Rule Pack directory to create.")
    var directory: String

    @Option(name: .long, help: "Pack identifier; defaults to the destination name.")
    var identifier: String?

    @Option(name: .long, help: "Human-readable pack name.")
    var name: String?

    @Flag(name: .long, help: "Preview every artifact without writing files.")
    var dryRun = false

    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "author create-pack" }

    mutating func validate() throws {
        try validateNonempty(directory, label: "directory")
        if let identifier {
            try validateNonempty(identifier, label: "identifier")
        }
        if let name {
            try validateNonempty(name, label: "name")
        }
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let target = resolvedURL(directory, in: context)
        let packIdentifier = identifier ?? defaultIdentifier(for: target.lastPathComponent)
        let packName = name ?? defaultName(for: target.lastPathComponent)
        let templates = RuleAuthoringTemplates().packArtifacts(
            identifier: packIdentifier,
            name: packName
        )
        if !dryRun {
            do {
                try RuleAuthoringFileWriter().writePack(templates, to: target)
            } catch let error as RuleAuthoringFileError {
                throw CLIError.ruleAuthoringFile(error)
            }
        }
        let output = RuleAuthoringCommandOutput(
            action: "create-pack",
            success: true,
            target: target.path,
            dryRun: dryRun,
            artifacts: templates.map {
                RuleAuthoringArtifactOutput(
                    path: $0.path,
                    content: $0.content,
                    written: !dryRun
                )
            }
        )
        return authoringDocument(output, in: context)
    }
}

private struct ValidatePackCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "validate-pack",
        abstract: "Validate a Rule Pack and execute its production fixtures."
    )

    @Argument(help: "Rule Pack directory to validate.")
    var directory: String

    @Option(
        name: .long,
        parsing: .upToNextOption,
        help: "Synthetic candidate paths to include in conflict and precedence previews."
    )
    var candidate: [String] = []

    @Flag(name: .long, help: "Explicitly confirm that validation must remain read-only.")
    var dryRun = false

    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "author validate-pack" }

    mutating func validate() throws {
        try validateNonempty(directory, label: "directory")
        let hasEmptyCandidate = candidate.contains {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        if hasEmptyCandidate {
            throw ValidationError("Candidate paths must not be empty.")
        }
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let report = try validationReport(
            directory: directory,
            candidates: candidate,
            dryRun: dryRun,
            context: context
        )
        return authoringDocument(report.output, in: context)
    }

    func exitCode(for document: OutputDocument) -> CLIExitCode {
        document.status == .success ? .success : .validationFailed
    }
}

private struct ExplainRuleCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "explain-rule",
        abstract: "Preview matching, precedence, recommendation, and explanation for one path."
    )

    @Argument(help: "Rule Pack directory to load.")
    var directory: String

    @Argument(help: "Synthetic candidate path; no filesystem lookup is performed.")
    var path: String

    @OptionGroup var globalOptions: GlobalOptions
    var frameworkCommandName: String { "author explain-rule" }

    mutating func validate() throws {
        try validateNonempty(directory, label: "directory")
        try validateNonempty(path, label: "path")
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let report = try validationReport(
            directory: directory,
            candidates: [path],
            dryRun: true,
            context: context
        )
        let base = report.output
        let output = RuleAuthoringCommandOutput(
            action: "explain-rule",
            success: base.success,
            target: base.target,
            dryRun: true,
            summary: base.summary,
            rules: base.rules,
            diagnostics: base.diagnostics,
            fixtures: base.fixtures,
            previews: base.previews
        )
        return authoringDocument(output, in: context)
    }

    func exitCode(for document: OutputDocument) -> CLIExitCode {
        document.status == .success ? .success : .validationFailed
    }
}

private func validationReport(
    directory: String,
    candidates: [String],
    dryRun: Bool,
    context: CLIContext
) throws -> RulePackAuthoringValidationReport {
    do {
        return try RulePackAuthoringValidator().validate(
            at: resolvedURL(directory, in: context),
            candidates: candidates,
            dryRun: dryRun,
            currentOwlyVersion: OwlyCore.version
        )
    } catch let error as CustomRuleValidationInputError {
        throw CLIError.ruleValidationInput(error)
    } catch let error as CLIError {
        throw error
    } catch {
        throw CLIError.ruleValidationInternalFailure
    }
}

private func templateDocument(
    action: String,
    defaultPath: String,
    content: String,
    file: String?,
    context: CLIContext
) throws -> OutputDocument {
    let target = file.map { resolvedURL($0, in: context) }
    if let target {
        do {
            try RuleAuthoringFileWriter().write(content, to: target)
        } catch let error as RuleAuthoringFileError {
            throw CLIError.ruleAuthoringFile(error)
        }
    }
    let output = RuleAuthoringCommandOutput(
        action: action,
        success: true,
        target: target?.path,
        artifacts: [
            RuleAuthoringArtifactOutput(
                path: target?.path ?? defaultPath,
                content: content,
                written: target != nil
            )
        ]
    )
    return authoringDocument(output, in: context)
}

private func authoringDocument(
    _ output: RuleAuthoringCommandOutput,
    in context: CLIContext
) -> OutputDocument {
    OutputDocument(
        status: output.success ? .success : .failure,
        message: RuleAuthoringFormatter().format(
            output,
            verbose: context.configuration.verbosity == .verbose
        ),
        fields: ["command": output.command, "action": output.action],
        payload: .ruleAuthoring(output)
    )
}

private func resolvedURL(_ path: String, in context: CLIContext) -> URL {
    URL(fileURLWithPath: path, relativeTo: context.currentDirectory).standardizedFileURL
}

private func validateNonempty(_ value: String, label: String) throws {
    guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        throw ValidationError("The \(label) must not be empty.")
    }
}

private func defaultIdentifier(for directoryName: String) -> String {
    let slug = directoryName.lowercased().map { character -> Character in
        character.isLetter || character.isNumber ? character : "-"
    }
    let collapsed = String(slug).split(separator: "-").joined(separator: "-")
    return collapsed.hasPrefix("owly-rules-") ? collapsed : "owly-rules-\(collapsed)"
}

private func defaultName(for directoryName: String) -> String {
    directoryName
        .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        .map { $0.prefix(1).uppercased() + $0.dropFirst() }
        .joined(separator: " ")
}
