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
                "--path",
                "/tmp/project",
                "--output",
                "json",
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
        XCTAssertEqual(scan.globalOptions.color, .never)
        XCTAssertTrue(scan.globalOptions.verbose)
        XCTAssertEqual(explain.path, "/tmp/item")
        XCTAssertEqual(search.keyword, "docker")
        XCTAssertTrue(clean.dryRun)
        XCTAssertTrue(clean.interactive)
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
