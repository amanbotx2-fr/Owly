import XCTest

@testable import StorageCLI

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
                "rules",
                "clean",
                "config",
                "version",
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
                "--interactive",
            ]) as? CleanCommand
        )

        XCTAssertEqual(scan.path, "/tmp/project")
        XCTAssertEqual(scan.globalOptions.output, .json)
        XCTAssertTrue(scan.globalOptions.pretty)
        XCTAssertEqual(scan.globalOptions.color, .never)
        XCTAssertTrue(scan.globalOptions.verbose)
        assertResolvedScanConfiguration(scan.globalOptions)
        XCTAssertEqual(explain.path, "/tmp/item")
        XCTAssertEqual(search.keyword, "docker")
        XCTAssertTrue(clean.dryRun)
        XCTAssertTrue(clean.interactive)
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

        XCTAssertTrue(help.contains("OVERVIEW: Owly is a macOS storage intelligence CLI."))
        XCTAssertTrue(help.contains("USAGE: owly <subcommand>"))

        for command in OwlyCommand.configuration.subcommands.compactMap({
            $0.configuration.commandName
        }) {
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
