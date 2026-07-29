import ArgumentParser
import Foundation
import StorageCore

/// Searches one existing StorageAnalysis without performing independent discovery.
struct SearchCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "search",
        abstract: "Search paths and classifications in one completed storage analysis.",
        usage: "owly search <query> [options]",
        discussion: CLIHelp.discussion(
            description:
                "Searches analyzed paths, names, applications, and categories without "
                + "performing a second filesystem search.",
            examples: [
                "owly search xcode",
                "owly search cache --risk review",
                "owly search docker --recommendation safe-to-clean",
                "owly search downloads --json --pretty",
            ],
            output:
                "Prints deterministically ranked matches with ownership, recommendation, "
                + "risk, and recoverable storage."
        )
    )

    @OptionGroup
    var globalOptions: GlobalOptions

    @Argument(help: "The case-insensitive path, name, application, or category query.")
    var query: String

    @Option(name: .long, help: "Filter by safe, review, or critical risk.")
    var risk: SearchRiskFilter?

    @Option(name: .long, help: "Filter by a structured recommendation.")
    var recommendation: SearchRecommendationFilter?

    @Option(name: .long, help: "Filter by a case-insensitive owner substring.")
    var owner: String?

    @Option(name: .long, help: "Filter by a storage category.")
    var category: SearchCategoryFilter?

    var frameworkCommandName: String {
        "search"
    }

    mutating func validate() throws {
        if normalizedQuery.isEmpty {
            throw ValidationError("The Search query cannot be empty.")
        }
        if owner?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            throw ValidationError("The Search owner filter cannot be empty.")
        }
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let progressWriter = context.progressWriter
        let progressHandler: ScannerProgressHandler?
        let shouldShowProgress =
            context.configuration.outputFormat == .terminal
            && context.configuration.verbosity != .quiet
        if shouldShowProgress {
            progressHandler = { progress in
                progressWriter.update(progress)
            }
        } else {
            progressHandler = nil
        }

        defer {
            progressWriter.finish()
        }

        let analysis: StorageAnalysis
        do {
            analysis = try await context.engine.analyze(
                path: context.currentDirectory,
                progress: progressHandler
            )
        } catch let error as StorageEngineError {
            throw CLIError.engine(error)
        } catch {
            throw CLIError.internalFailure
        }

        let output = SearchOutputBuilder().build(
            from: analysis,
            query: normalizedQuery,
            filters: SearchFiltersOutput(
                risk: risk?.value,
                recommendation: recommendation?.value,
                owner: owner?.trimmingCharacters(in: .whitespacesAndNewlines),
                category: category?.value
            )
        )
        let message = SearchTerminalFormatter().render(
            output,
            verbosity: context.configuration.verbosity
        )

        return OutputDocument(
            status: .success,
            message: message,
            fields: [
                "command": frameworkCommandName,
                "schemaVersion": String(output.schemaVersion),
            ],
            payload: .search(output)
        )
    }

    private var normalizedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

enum SearchRiskFilter: String, CaseIterable, ExpressibleByArgument {
    case safe
    case review
    case critical

    var value: RiskLevel {
        switch self {
        case .safe:
            .safe
        case .review:
            .review
        case .critical:
            .critical
        }
    }
}

enum SearchRecommendationFilter: String, CaseIterable, ExpressibleByArgument {
    case keep
    case safeToClean = "safe-to-clean"
    case requiresReview = "requires-review"
    case systemManaged = "system-managed"

    var value: SearchRecommendationKind {
        switch self {
        case .keep:
            .keep
        case .safeToClean:
            .safeToClean
        case .requiresReview:
            .requiresReview
        case .systemManaged:
            .systemManaged
        }
    }
}

enum SearchCategoryFilter: String, CaseIterable, ExpressibleByArgument {
    case cache
    case buildArtifact = "build-artifact"
    case applicationData = "application-data"
    case developerTool = "developer-tool"
    case downloads
    case media
    case logs
    case system
    case userData = "user-data"
    case other

    var value: RuleCategory {
        switch self {
        case .cache:
            .cache
        case .buildArtifact:
            .buildArtifact
        case .applicationData:
            .applicationData
        case .developerTool:
            .developerTool
        case .downloads:
            .downloads
        case .media:
            .media
        case .logs:
            .logs
        case .system:
            .system
        case .userData:
            .userData
        case .other:
            .other
        }
    }
}
