import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class CLIContextTests: XCTestCase {
    func testDefaultContextSelectsTerminalOutputAndConstructsFacade() {
        let context = CLIContext()

        XCTAssertEqual(context.configuration, CLIConfiguration())
        XCTAssertEqual(context.outputWriter.format, .terminal)
        XCTAssertEqual(context.engine.configuration, StorageEngineConfiguration())
    }

    func testJSONConfigurationSelectsJSONWriter() {
        let configuration = CLIConfiguration(
            outputFormat: .json,
            colorMode: .never,
            verbosity: .quiet
        )
        let context = CLIContext(
            configuration: configuration,
            engine: StorageEngine(
                configuration: StorageEngineConfiguration(
                    ruleSource: .provided([])
                )
            )
        )

        XCTAssertEqual(context.configuration, configuration)
        XCTAssertEqual(context.outputWriter.format, .json)
        XCTAssertTrue(context.outputWriter is JSONPrinter)
    }

    func testConfigurationCodableAndCasesAreStable() throws {
        let configuration = CLIConfiguration(
            outputFormat: .json,
            colorMode: .always,
            verbosity: .verbose
        )
        let decoded = try JSONDecoder().decode(
            CLIConfiguration.self,
            from: JSONEncoder().encode(configuration)
        )

        XCTAssertEqual(decoded, configuration)
        XCTAssertEqual(OutputFormat.allCases, [.terminal, .json])
        XCTAssertEqual(ColorMode.allCases, [.automatic, .always, .never])
        XCTAssertEqual(Verbosity.allCases, [.quiet, .normal, .verbose])
    }

    func testExitCodesAreUniqueAndErrorsMapDeterministically() {
        XCTAssertEqual(
            Set(CLIExitCode.allCases.map(\.rawValue)).count,
            CLIExitCode.allCases.count
        )
        XCTAssertTrue(CLIExitCode.success.isSuccess)
        XCTAssertFalse(CLIExitCode.validationFailed.isSuccess)
        XCTAssertFalse(CLIExitCode.software.isSuccess)
        XCTAssertEqual(
            CLIError.invalidArguments(message: "invalid").exitCode,
            .usage
        )
        XCTAssertEqual(
            CLIError.engine(
                .scanner(.permissionDenied(path: "/protected"))
            ).exitCode,
            .noPermission
        )
        XCTAssertEqual(
            CLIError.engine(
                .scanner(.itemNotFound(path: "/missing"))
            ).exitCode,
            .noInput
        )
        XCTAssertEqual(
            CLIError.engine(
                .ruleCompilation(.missingPathPatterns(ruleID: "invalid"))
            ).exitCode,
            .dataError
        )
    }
}
