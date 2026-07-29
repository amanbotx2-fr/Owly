import ArgumentParser
import Foundation
import StorageCore

/// Exports one read-only projection of an existing StorageEngine analysis.
struct ReportCommand: ContextualCommand {
    static let configuration = CommandConfiguration(
        commandName: "report",
        abstract: "Render an immutable storage analysis as Markdown, JSON, or CSV.",
        usage: "owly report [--markdown | --json | --csv] [--output <file>] [options]",
        discussion: CLIHelp.discussion(
            description:
                "Builds one read-only report from the current directory's analysis. "
                + "Markdown is selected when no format flag is supplied.",
            examples: [
                "owly report",
                "owly report --markdown --output owly-report.md",
                "owly report --json --pretty",
                "owly report --csv --output owly-report.csv",
            ],
            output:
                "Writes the selected report to standard output, or saves UTF-8 content "
                + "atomically when '--output' is supplied."
        )
    )

    @Flag(name: .long, help: "Render GitHub-compatible Markdown.")
    var markdown = false

    @Flag(name: .long, help: "Render versioned deterministic JSON.")
    var json = false

    @Flag(name: .long, help: "Render RFC 4180 CSV.")
    var csv = false

    @Option(name: .customLong("output"), help: "Write the report to this file instead of stdout.")
    var outputPath: String?

    @Flag(name: .long, help: "Indent JSON output.")
    var pretty = false

    @Flag(name: .long, help: "Include analyzed-node details where supported.")
    var verbose = false

    @Flag(name: .customLong("no-color"), help: "Disable ANSI colors in confirmation output.")
    var noColor = false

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
            throw ValidationError("Select only one of --markdown, --json, or --csv.")
        }
        if pretty && selectedFormat != .json {
            throw ValidationError("--pretty can only be used with --json.")
        }
        if outputPath?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            throw ValidationError("The report output path cannot be empty.")
        }
    }

    func execute(in context: CLIContext) async throws -> OutputDocument {
        let analysis = try await analyze(context: context)
        let cleanupPlan = CleanupPlanner().plan(
            from: analysis,
            isDryRun: true
        )
        let document = ReportBuilder().build(
            from: analysis,
            cleanupPlan: cleanupPlan,
            generatedAt: context.currentDate()
        )
        let report = try render(document)

        guard let outputPath else {
            return outputDocument(
                message: report,
                document: document
            )
        }

        let outputURL = resolvedOutputURL(
            outputPath,
            in: context
        )
        try await write(
            report,
            to: outputURL,
            context: context
        )
        return outputDocument(
            message: fileConfirmation(
                outputURL,
                document: document
            ),
            document: document
        )
    }

    private var selectedFormat: ReportFormat {
        if json {
            return .json
        }
        if csv {
            return .csv
        }
        return .markdown
    }

    private var selectedFormatCount: Int {
        [markdown, json, csv].filter { $0 }.count
    }

    private func analyze(context: CLIContext) async throws -> StorageAnalysis {
        do {
            return try await context.engine.analyze(
                path: context.currentDirectory
            )
        } catch let error as StorageEngineError {
            throw CLIError.engine(error)
        } catch {
            throw CLIError.internalFailure
        }
    }

    private func render(_ document: ReportDocument) throws -> String {
        do {
            switch selectedFormat {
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
            }
        } catch let error as ReportError {
            throw CLIError.report(error)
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
        document: ReportDocument
    ) -> OutputDocument {
        OutputDocument(
            status: .success,
            message: message,
            fields: [
                "command": frameworkCommandName,
                "format": selectedFormat.rawValue,
                "schemaVersion": String(document.schemaVersion),
            ]
        )
    }

    private func fileConfirmation(
        _ url: URL,
        document: ReportDocument
    ) -> String {
        var rows = [
            ("Path", url.path),
            ("Format", selectedFormat.rawValue.uppercased()),
        ]
        if verbose {
            rows.append(
                ("Analyzed nodes", String(document.statistics.analyzedNodes))
            )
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
