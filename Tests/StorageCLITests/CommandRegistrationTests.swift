import XCTest

@testable import StorageCLI

// swiftlint:disable:next type_body_length
final class CommandRegistrationTests: XCTestCase {
    func testRegistersEveryPhaseSevenCommandInStableOrder() {
        XCTAssertEqual(
            OwlyCommand.configuration.subcommands.compactMap {
                $0.configuration.commandName
            },
            [
                "scan",
                "doctor",
                "explain",
                "search",
                "applications",
                "rules",
                "packs",
                "validate-rules",
                "clean",
                "report",
                "config",
                "version",
                "author",
            ]
        )
    }

    func testParsesCommandArgumentsAndGlobalOptions() throws {
        let scan = try XCTUnwrap(
            try OwlyCommand.parseAsRoot([
                "scan",
                "/tmp/project",
                "--output",
                "json",
                "--pretty",
                "--color",
                "never",
                "--verbose",
            ]) as? ScanCommand
        )
        let explain = try XCTUnwrap(
            try OwlyCommand.parseAsRoot([
                "explain",
                "/tmp/item",
            ]) as? ExplainCommand
        )
        let search = try XCTUnwrap(
            try OwlyCommand.parseAsRoot([
                "search",
                "docker",
            ]) as? SearchCommand
        )
        let clean = try XCTUnwrap(
            try OwlyCommand.parseAsRoot([
                "clean",
                "--dry-run",
                "--recommendation",
                "safe",
            ]) as? CleanCommand
        )

        XCTAssertEqual(scan.path, "/tmp/project")
        XCTAssertEqual(scan.globalOptions.output, .json)
        XCTAssertTrue(scan.globalOptions.pretty)
        XCTAssertEqual(scan.globalOptions.color, .never)
        XCTAssertTrue(scan.globalOptions.verbose)
        assertResolvedScanConfiguration(scan.globalOptions)
        XCTAssertEqual(explain.path, "/tmp/item")
        XCTAssertEqual(search.query, "docker")
        XCTAssertTrue(clean.dryRun)
        XCTAssertFalse(clean.apply)
        XCTAssertEqual(clean.recommendation, .safe)
    }

    func testParsesDoctorPathAndPresentationOptions() throws {
        let doctor = try XCTUnwrap(
            try OwlyCommand.parseAsRoot([
                "doctor",
                "/tmp/diagnose",
                "--json",
                "--pretty",
                "--no-color",
                "--verbose",
            ]) as? DoctorCommand
        )

        XCTAssertEqual(doctor.path, "/tmp/diagnose")
        XCTAssertTrue(doctor.globalOptions.json)
        XCTAssertTrue(doctor.globalOptions.pretty)
        XCTAssertTrue(doctor.globalOptions.noColor)
        XCTAssertTrue(doctor.globalOptions.verbose)
    }

    func testParsesExplainPathAndPresentationOptions() throws {
        let explain = try XCTUnwrap(
            try OwlyCommand.parseAsRoot([
                "explain",
                "/tmp/item",
                "--json",
                "--pretty",
                "--no-color",
                "--verbose",
            ]) as? ExplainCommand
        )

        XCTAssertEqual(explain.path, "/tmp/item")
        XCTAssertTrue(explain.globalOptions.json)
        XCTAssertTrue(explain.globalOptions.pretty)
        XCTAssertTrue(explain.globalOptions.noColor)
        XCTAssertTrue(explain.globalOptions.verbose)
    }

    func testParsesSearchQueryFiltersAndPresentationOptions() throws {
        let search = try XCTUnwrap(
            try OwlyCommand.parseAsRoot([
                "search",
                "docker",
                "--risk",
                "safe",
                "--recommendation",
                "safe-to-clean",
                "--owner",
                "Docker",
                "--category",
                "cache",
                "--json",
                "--pretty",
                "--no-color",
                "--verbose",
            ]) as? SearchCommand
        )

        XCTAssertEqual(search.query, "docker")
        XCTAssertEqual(search.risk, .safe)
        XCTAssertEqual(search.recommendation, .safeToClean)
        XCTAssertEqual(search.owner, "Docker")
        XCTAssertEqual(search.category, .cache)
        XCTAssertTrue(search.globalOptions.json)
        XCTAssertTrue(search.globalOptions.pretty)
        XCTAssertTrue(search.globalOptions.noColor)
        XCTAssertTrue(search.globalOptions.verbose)
    }

    func testParsesCleanApplyAndPresentationOptions() throws {
        let clean = try XCTUnwrap(
            try OwlyCommand.parseAsRoot([
                "clean",
                "--apply",
                "--recommendation",
                "safe",
                "--json",
                "--pretty",
                "--quiet",
                "--no-color",
            ]) as? CleanCommand
        )

        XCTAssertFalse(clean.dryRun)
        XCTAssertTrue(clean.apply)
        XCTAssertEqual(clean.recommendation, .safe)
        XCTAssertTrue(clean.globalOptions.json)
        XCTAssertTrue(clean.globalOptions.pretty)
        XCTAssertTrue(clean.globalOptions.quiet)
        XCTAssertTrue(clean.globalOptions.noColor)
    }

    func testParsesReportFormatFileAndPresentationOptions() throws {
        let report = try XCTUnwrap(
            try OwlyCommand.parseAsRoot([
                "report",
                "--csv",
                "--output",
                "storage.csv",
                "--verbose",
                "--no-color",
            ]) as? ReportCommand
        )

        XCTAssertTrue(report.csv)
        XCTAssertFalse(report.json)
        XCTAssertFalse(report.markdown)
        XCTAssertEqual(report.outputPath, "storage.csv")
        XCTAssertTrue(report.verbose)
        XCTAssertTrue(report.noColor)
        XCTAssertEqual(report.globalOptions.output, .terminal)
    }

    func testParsesLegacyScanPathAndNoColorOption() throws {
        let scan = try XCTUnwrap(
            try OwlyCommand.parseAsRoot([
                "scan",
                "--path",
                "/tmp/legacy",
                "--no-color",
            ]) as? ScanCommand
        )

        XCTAssertNil(scan.path)
        XCTAssertEqual(scan.pathOption, "/tmp/legacy")
        XCTAssertTrue(scan.globalOptions.noColor)
        XCTAssertEqual(
            scan.globalOptions.configuration(
                overriding: CLIConfiguration()
            ).colorMode,
            .never
        )
    }

    func testInvalidCommandProducesArgumentParserMessage() {
        XCTAssertThrowsError(
            try OwlyCommand.parseAsRoot(["not-a-command"])
        ) { error in
            let message = OwlyCommand.fullMessage(for: error)
            XCTAssertTrue(message.contains("Unexpected argument 'not-a-command'"))
            XCTAssertTrue(message.contains("Usage: owly <subcommand>"))
            XCTAssertFalse(message.contains("StorageCLI."))
        }
    }

    func testConflictingGlobalOptionsAreRejected() {
        XCTAssertThrowsError(
            try OwlyCommand.parseAsRoot([
                "version",
                "--verbose",
                "--quiet",
            ])
        ) { error in
            XCTAssertTrue(
                OwlyCommand.fullMessage(for: error).contains(
                    "--verbose and --quiet cannot be used together."
                )
            )
        }

        XCTAssertThrowsError(
            try OwlyCommand.parseAsRoot([
                "scan",
                "--no-color",
                "--color",
                "always",
            ])
        ) { error in
            XCTAssertTrue(
                OwlyCommand.fullMessage(for: error).contains(
                    "--no-color cannot be combined with --color always."
                )
            )
        }
    }

    func testHelpGenerationContainsEveryRegisteredCommand() {
        let help = OwlyCommand.helpMessage(columns: 100)

        XCTAssertTrue(
            help.contains(
                "OVERVIEW: Owly explains storage usage and identifies safe recovery"
            )
        )
        XCTAssertTrue(help.contains("USAGE: owly <subcommand>"))

        for command in OwlyCommand.configuration.subcommands
        where command.configuration.shouldDisplay {
            guard let command = command.configuration.commandName else {
                continue
            }
            XCTAssertTrue(help.contains(command))
        }
    }

    func testSubcommandHelpPreservesRootCommandContext() {
        let help = OwlyCommand.helpMessage(for: ExplainCommand.self)
        let namedHelp = OwlyCommand.helpMessage(forCommandNamed: "explain")

        XCTAssertTrue(help.contains("USAGE: owly explain"))
        XCTAssertTrue(help.contains("<path>"))
        XCTAssertEqual(namedHelp, help)
    }
}

private extension CommandRegistrationTests {
    func assertResolvedScanConfiguration(_ options: GlobalOptions) {
        XCTAssertEqual(
            options.configuration(overriding: CLIConfiguration()),
            CLIConfiguration(
                outputFormat: .json,
                colorMode: .never,
                verbosity: .verbose,
                prettyPrinted: true
            )
        )
    }
}
