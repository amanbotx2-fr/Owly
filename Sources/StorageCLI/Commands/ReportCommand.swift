import ArgumentParser
import Foundation
import StorageCore

/// Exports one read-only projection of an existing StorageEngine analysis.
struct ReportCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "report",
        abstract: "Render an immutable storage analysis as Markdown, JSON, CSV, or HTML.",
        usage:
            "owly report [--markdown | --json | --csv | --html <file>] "
            + "[--output <file>] [options]",
        discussion: CLIHelp.discussion(
            description:
                "Builds one read-only report from the current directory's analysis. "
                + "Markdown is selected when no format flag is supplied.",
            examples: [
                "owly report",
                "owly report --markdown --output owly-report.md",
                "owly report --json --pretty",
                "owly report --csv --output owly-report.csv",
                "owly report --html owly-report.html --theme auto",
                "owly report --html owly-report.html --open",
            ],
            output:
                "Writes Markdown, JSON, or CSV to standard output unless '--output' is supplied. "
                + "HTML is always saved as one standalone UTF-8 document."
        )
    )

    @Flag(name: .long, help: "Render GitHub-compatible Markdown.")
    var markdown = false

    @Flag(name: .long, help: "Render versioned deterministic JSON.")
    var json = false

    @Flag(name: .long, help: "Render RFC 4180 CSV.")
    var csv = false

    @Option(name: .customLong("html"), help: "Write a standalone HTML report to this file.")
    var htmlPath: String?

    @Option(name: .customLong("output"), help: "Write the report to this file instead of stdout.")
    var outputPath: String?

    @Flag(name: .long, help: "Indent JSON output.")
    var pretty = false

    @Flag(name: .long, help: "Include analyzed-node details where supported.")
    var verbose = false

    @Flag(name: .customLong("no-color"), help: "Disable ANSI colors in confirmation output.")
    var noColor = false

    @Flag(
        name: .customLong("open"),
        inversion: .prefixedNo,
        exclusivity: .exclusive,
        help: "Open the written HTML report with the default app."
    )
    var openAfterWriting: Bool?

    @Option(name: .customLong("theme"), help: "HTML theme: auto, light, or dark.")
    var themeName: String?

    var globalOptions: GlobalOptions {
        var options = GlobalOptions()
        options.output = .terminal
        options.json = false
        options.pretty = pretty
        options.color = nil
        options.verbose = verbose
        options.quiet = false
        options.noColor = noColor
        return options
    }

    var frameworkCommandName: String {
        "report"
    }

    mutating func validate() throws {
        if selectedFormatCount > 1 {
            throw ValidationError("Select only one of --markdown, --json, --csv, or --html.")
        }
        if outputPath?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            throw ValidationError("The report output path cannot be empty.")
        }
        if htmlPath?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            throw ValidationError("The HTML report path cannot be empty.")
        }
        if htmlPath != nil, outputPath != nil {
            throw ValidationError("--html already specifies its output file; do not add --output.")
        }
        if let themeName, HTMLTheme(rawValue: themeName) == nil {
            throw ValidationError("--theme must be one of: auto, light, or dark.")
        }
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let settings = effectiveSettings(in: context)
        try validate(settings)
        let analysis = try await analyze(context: context)
        return try await buildReport(
            analysis: analysis,
            settings: settings,
            context: context
        )
    }

    private func validate(_ settings: EffectiveReportSettings) throws {
        if pretty && settings.format != .json {
            throw CLIError.invalidArguments(message: "--pretty can only be used with JSON reports.")
        }
        if openAfterWriting != nil || themeName != nil, settings.format != .html {
            throw CLIError.invalidArguments(
                message: "--open, --no-open, and --theme can only be used with HTML reports."
            )
        }
    }

    private func buildReport(
        analysis: StorageAnalysis,
        settings: EffectiveReportSettings,
        context: CLIContext
    ) async throws -> OutputDocument {
        let cleanupPlan = CleanupPlanner().plan(
            from: analysis,
            isDryRun: true
        )
        let document = ReportBuilder().build(
            from: analysis,
            cleanupPlan: cleanupPlan,
            generatedAt: context.currentDate()
        )
        let report = try render(
            document,
            analysis: analysis,
            ruleRuntimeReport: try runtimeReportIfNeeded(context: context, format: settings.format),
            settings: settings
        )

        guard let destinationPath = settings.destinationPath else {
            return outputDocument(
                message: report,
                document: document,
                format: settings.format
            )
        }

        let outputURL = resolvedOutputURL(
            destinationPath,
            in: context
        )
        try await write(
            report,
            to: outputURL,
            context: context
        )
        if settings.openAfterWriting {
            try await openReport(
                at: outputURL,
                context: context
            )
        }
        return outputDocument(
            message: fileConfirmation(
                outputURL,
                document: document,
                settings: settings
            ),
            document: document,
            format: settings.format
        )
    }

    private var explicitlySelectedFormat: ReportFormat? {
        if htmlPath != nil {
            return .some(.html)
        }
        if json {
            return .some(.json)
        }
        if csv {
            return .some(.csv)
        }
        if markdown {
            return .some(.markdown)
        }
        return nil
    }

    private var selectedFormatCount: Int {
        [markdown, json, csv, htmlPath != nil].filter { $0 }.count
    }

    private func effectiveSettings(in context: CLIContext) -> EffectiveReportSettings {
        let configuration = context.persistentConfiguration.configuration
        let format = explicitlySelectedFormat ?? configuration.report.defaultFormat.reportFormat
        let destinationPath: String? =
            format == .html
            ? htmlPath ?? outputPath ?? "owly-report.html"
            : outputPath
        return EffectiveReportSettings(
            format: format,
            destinationPath: destinationPath,
            theme: HTMLTheme(
                rawValue: themeName ?? configuration.report.html.theme.rawValue
            ) ?? .auto,
            openAfterWriting: openAfterWriting ?? configuration.report.html.open
        )
    }
}

private struct EffectiveReportSettings {
    let format: ReportFormat
    let destinationPath: String?
    let theme: HTMLTheme
    let openAfterWriting: Bool
}

private extension ReportCommand {
    private func analyze(context: CLIContext) async throws -> StorageAnalysis {
        do {
            return try await context.analyze(
                path: context.currentDirectory
            )
        } catch let error as StorageEngineError {
            throw CLIError.engine(error)
        } catch {
            throw CLIError.internalFailure
        }
    }

    private func render(
        _ document: ReportDocument,
        analysis: StorageAnalysis,
        ruleRuntimeReport: RuleRuntimeReport?,
        settings: EffectiveReportSettings
    ) throws -> String {
        do {
            switch settings.format {
            case .markdown:
                return try MarkdownReportRenderer(
                    verbose: verbose
                ).render(document)
            case .json:
                return try JSONReportRenderer(
                    prettyPrinted: pretty
                ).render(document)
            case .csv:
                return try CSVReportRenderer().render(document)
            case .html:
                let htmlDocument = HTMLReportBuilder().build(
                    report: document,
                    from: analysis,
                    ruleRuntimeReport: ruleRuntimeReport
                )
                return try HTMLReportRenderer(
                    theme: settings.theme
                ).render(htmlDocument)
            }
        } catch let error as ReportError {
            throw CLIError.report(error)
        } catch {
            throw CLIError.internalFailure
        }
    }

    private func runtimeReportIfNeeded(
        context: CLIContext,
        format: ReportFormat
    ) throws -> RuleRuntimeReport? {
        guard format == .html else {
            return nil
        }
        do {
            return try context.ruleRuntimeReport()
        } catch let error as StorageEngineError {
            throw CLIError.engine(error)
        } catch {
            throw CLIError.internalFailure
        }
    }

    private func write(
        _ report: String,
        to url: URL,
        context: CLIContext
    ) async throws {
        do {
            try await context.reportFileWriter.write(
                report,
                to: url
            )
        } catch let error as ReportError {
            throw CLIError.report(error)
        } catch {
            throw CLIError.report(
                .outputWriteFailed(path: url.path)
            )
        }
    }

    private func openReport(
        at url: URL,
        context: CLIContext
    ) async throws {
        guard await context.reportOpener.openReport(at: url) else {
            throw CLIError.report(
                .outputOpenFailed(path: url.path)
            )
        }
    }

    private func resolvedOutputURL(
        _ path: String,
        in context: CLIContext
    ) -> URL {
        URL(
            fileURLWithPath: path,
            relativeTo: context.currentDirectory
        ).standardizedFileURL
    }

    private func outputDocument(
        message: String,
        document: ReportDocument,
        format: ReportFormat
    ) -> OutputDocument {
        OutputDocument(
            status: .success,
            message: message,
            fields: [
                "command": frameworkCommandName,
                "format": format.rawValue,
                "schemaVersion": String(document.schemaVersion),
            ]
        )
    }

    private func fileConfirmation(
        _ url: URL,
        document: ReportDocument,
        settings: EffectiveReportSettings
    ) -> String {
        var rows = [
            ("Path", url.path),
            ("Format", settings.format.rawValue.uppercased()),
        ]
        if verbose {
            rows.append(
                ("Analyzed nodes", String(document.statistics.analyzedNodes))
            )
        }
        if settings.format == .html {
            rows.append(("Theme", settings.theme.rawValue.capitalized))
            rows.append(("Opened", settings.openAfterWriting ? "Yes" : "No"))
        }
        return TerminalLayout.document(
            title: "Report",
            lead: "✓ Report written",
            sections: [
                TerminalLayout.section(
                    "Details",
                    rows: rows
                )
            ]
        )
    }
}
