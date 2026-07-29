import StorageCore
import XCTest

@testable import StorageCLI

final class OwlyCLITests: XCTestCase {
    func testNoArgumentsReturnsRootHelp() throws {
        let cli = makeCLI()
        let execution = try waitForCLIResult {
            await cli.run(arguments: [])
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("USAGE: owly <subcommand>"))
        XCTAssertTrue(execution.output.contains("version"))
    }

    func testVersionCommandSupportsTerminalAndJSONOutput() throws {
        let cli = makeCLI()
        let terminal = try waitForCLIResult {
            await cli.run(arguments: ["version"])
        }
        let json = try waitForCLIResult {
            await cli.run(arguments: [
                "version",
                "--json",
            ])
        }

        XCTAssertEqual(terminal, CLIExecution(exitCode: .success, output: "Owly 1.0.0"))
        XCTAssertEqual(json.exitCode, .success)
        XCTAssertEqual(
            json.output,
            #"{"fields":{"command":"version","version":"1.0.0"},"message":"Owly 1.0.0","status":"success"}"#
        )
    }

    func testVersionFlagExitsSuccessfullyAtRootAndSubcommandLevels() throws {
        let cli = makeCLI()
        let root = try waitForCLIResult {
            await cli.run(arguments: ["--version"])
        }
        let subcommand = try waitForCLIResult {
            await cli.run(arguments: ["scan", "--version"])
        }

        XCTAssertEqual(
            root,
            CLIExecution(exitCode: .success, output: "1.0.0")
        )
        XCTAssertEqual(subcommand, root)
    }

    func testEveryBehaviorFreeCommandExecutesThroughSharedContext() throws {
        let cli = makeCLI()
        let invocations = [
            ["rules"],
            ["config"],
        ]

        for arguments in invocations {
            let execution = try waitForCLIResult {
                await cli.run(arguments: arguments)
            }

            XCTAssertEqual(execution.exitCode, .success)
            XCTAssertTrue(execution.output.contains("ℹ Command available"))
            XCTAssertTrue(execution.output.contains("Registered"))
        }
    }

    func testInvalidCommandUsesTypedUsageExitWithoutRawSwiftErrors() throws {
        let cli = makeCLI()
        let execution = try waitForCLIResult {
            await cli.run(arguments: ["invalid-command"])
        }

        XCTAssertEqual(execution.exitCode, .usage)
        XCTAssertTrue(execution.output.contains("Unexpected argument 'invalid-command'"))
        XCTAssertFalse(execution.output.contains("ParserError"))
        XCTAssertFalse(execution.output.contains("StorageCLI."))
    }

    func testHelpRequestReturnsSuccess() throws {
        let cli = makeCLI()
        let execution = try waitForCLIResult {
            await cli.run(arguments: [
                "explain",
                "--help",
            ])
        }

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.contains("USAGE: owly explain"))
        XCTAssertTrue(execution.output.contains("<path>"))
    }

    func testRepeatedExecutionsAreDeterministic() throws {
        let cli = makeCLI()

        let first = try waitForCLIResult {
            await cli.run(arguments: [
                "version",
                "--output",
                "json",
            ])
        }
        let second = try waitForCLIResult {
            await cli.run(arguments: [
                "version",
                "--output",
                "json",
            ])
        }

        XCTAssertEqual(first, second)
    }

    private func makeCLI() -> OwlyCLI {
        OwlyCLI(
            context: CLIContext(
                configuration: CLIConfiguration(),
                engine: StorageEngine(
                    configuration: StorageEngineConfiguration(
                        ruleSource: .provided([])
                    )
                )
            )
        )
    }
}
