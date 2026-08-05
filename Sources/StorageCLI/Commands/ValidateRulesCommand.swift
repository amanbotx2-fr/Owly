import ArgumentParser
import Foundation
import StorageCore

/// Validates custom-rule collections without running storage analysis.
struct ValidateRulesCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "validate-rules",
        abstract: "Validate custom rule files without scanning storage.",
        usage: "owly validate-rules [path] [options]",
        discussion: CLIHelp.discussion(
            description:
                "Validates one custom-rule file or the direct supported files in a directory "
                + "through the same deterministic pipeline used during Owly startup.",
            examples: [
                "owly validate-rules",
                "owly validate-rules ./rules",
                "owly validate-rules ./company.yaml --verbose",
                "owly validate-rules ./rules --json --pretty",
            ],
            output:
                "Prints per-file results and ordered diagnostics. JSON output uses schema "
                + "version 1 for CI, editor, and pre-commit integrations.",
            exitCodes: [.success, .validationFailed, .noPermission, .generalFailure]
        )
    )

    @Argument(help: "Rule file or directory; defaults to ~/.config/owly/rules.")
    var path: String?

    @Flag(name: .customLong("run-tests"), help: .hidden)
    var runTests = false

    @OptionGroup
    var globalOptions: GlobalOptions

    var frameworkCommandName: String {
        "validate-rules"
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let target = resolvedTarget(in: context)
        if runTests {
            return try executeFixtures(at: target, in: context)
        }

        let report: CustomRuleCollectionValidationReport
        do {
            report = try CustomRuleCollectionValidator().validate(
                at: target,
                missingDirectoryIsEmpty: path == nil
            )
        } catch let error as CustomRuleValidationInputError {
            throw CLIError.ruleValidationInput(error)
        } catch {
            throw CLIError.ruleValidationInternalFailure
        }

        let output = RuleValidationOutputBuilder().build(from: report)
        return OutputDocument(
            status: output.success ? .success : .failure,
            message: RuleValidationFormatter().format(
                output,
                verbose: context.configuration.verbosity == .verbose
            ),
            fields: ["command": frameworkCommandName],
            payload: .ruleValidation(output)
        )
    }

    func exitCode(for document: OutputDocument) -> CLIExitCode {
        switch document.payload {
        case .ruleValidation(let output):
            return output.success ? .success : .validationFailed
        case .ruleFixtures(let output):
            return output.success ? .success : .validationFailed
        default:
            return .generalFailure
        }
    }

    private func executeFixtures(
        at target: URL,
        in context: CLIContext
    ) throws -> OutputDocument {
        let startedAt = context.currentDate()
        let report: RuleFixtureRunReport
        do {
            report = try RuleFixtureRunner().run(
                at: target,
                currentOwlyVersion: OwlyCore.version
            )
        } catch let error as CustomRuleValidationInputError {
            throw CLIError.ruleValidationInput(error)
        } catch {
            throw CLIError.ruleValidationInternalFailure
        }

        let output = RuleFixtureCommandOutput(report: report)
        let elapsed = max(0, context.currentDate().timeIntervalSince(startedAt))
        return OutputDocument(
            status: output.success ? .success : .failure,
            message: RuleFixtureFormatter().format(output, elapsed: elapsed),
            fields: ["command": "validate-rules-tests"],
            payload: .ruleFixtures(output)
        )
    }

    private func resolvedTarget(in context: CLIContext) -> URL {
        guard let path else {
            return CustomRuleLoader.defaultDirectory(
                homeDirectory: context.homeDirectory
            )
        }
        return URL(
            fileURLWithPath: path,
            relativeTo: context.currentDirectory
        ).standardizedFileURL
    }
}
