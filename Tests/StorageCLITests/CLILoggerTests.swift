import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class CLILoggerTests: XCTestCase {
    func testDefaultLoggerEmitsErrorsOnly() {
        let sink = LogTextSink()
        let logger = CLILogger(
            minimumLevel: .error,
            sink: { sink.append($0) }
        )

        logger.log(.error, "operation.failed", metadata: ["path": "/fixture"])
        logger.log(.warning, "operation.warning")
        logger.log(.info, "operation.info")
        logger.log(.debug, "operation.debug")
        logger.log(.trace, "operation.trace")

        XCTAssertEqual(
            sink.values,
            ["[error] operation.failed path=/fixture"]
        )
    }

    func testLoggingMetadataIsSortedAndNewlinesAreSanitized() {
        let sink = LogTextSink()
        let logger = CLILogger(
            minimumLevel: .trace,
            sink: { sink.append($0) }
        )

        logger.log(
            .debug,
            "command\nstarted",
            metadata: [
                "zeta": "last",
                "alpha": "first\nline",
            ]
        )

        XCTAssertEqual(
            sink.values,
            ["[debug] command started alpha=first line zeta=last"]
        )
    }

    func testConfiguredTimestampsUseTheInjectedClock() {
        let sink = LogTextSink()
        let logger = CLILogger(
            minimumLevel: .error,
            includeTimestamps: true,
            currentDate: { Date(timeIntervalSince1970: 0) },
            sink: { sink.append($0) }
        )

        logger.log(.error, "operation.failed")

        XCTAssertEqual(
            sink.values,
            ["[1970-01-01T00:00:00Z] [error] operation.failed"]
        )
    }

    func testVerboseCommandEnablesStructuredDebugLogging() throws {
        let sink = LogTextSink()
        let execution = try runVersion(
            arguments: ["version", "--verbose"],
            environment: [:],
            sink: sink
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(
            sink.values,
            [
                "[debug] command.started command=version",
                "[info] command.completed command=version exitCode=0",
            ]
        )
    }

    func testEnvironmentOverrideSupportsTraceLogging() throws {
        let sink = LogTextSink()
        let execution = try runVersion(
            arguments: ["version"],
            environment: ["OWLY_LOG_LEVEL": "trace"],
            sink: sink
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertEqual(
            sink.values,
            [
                "[debug] command.started command=version",
                "[trace] command.rendering command=version format=terminal",
                "[info] command.completed command=version exitCode=0",
            ]
        )
    }

    func testJSONModeDisablesLoggingEvenWithEnvironmentOverride() throws {
        let sink = LogTextSink()
        let execution = try runVersion(
            arguments: ["version", "--json"],
            environment: ["OWLY_LOG_LEVEL": "trace"],
            sink: sink
        )

        XCTAssertEqual(execution.exitCode, .success)
        XCTAssertTrue(execution.output.hasPrefix("{"))
        XCTAssertTrue(sink.values.isEmpty)
    }

    func testMalformedEnvironmentOverrideUsesTypedConfigurationError() throws {
        let sink = LogTextSink()
        let execution = try runVersion(
            arguments: ["version"],
            environment: ["OWLY_LOG_LEVEL": "everything"],
            sink: sink
        )

        XCTAssertEqual(execution.exitCode, .usage)
        XCTAssertTrue(execution.output.contains("Error: Invalid configuration"))
        XCTAssertTrue(execution.output.contains("OWLY_LOG_LEVEL 'everything'"))
        XCTAssertTrue(execution.output.contains("Suggestions:"))
        XCTAssertTrue(sink.values.isEmpty)
    }

    private func runVersion(
        arguments: [String],
        environment: [String: String],
        sink: LogTextSink
    ) throws -> CLIExecution {
        let cli = OwlyCLI(
            context: CLIContext(
                configuration: CLIConfiguration(),
                engine: StorageEngine(
                    configuration: StorageEngineConfiguration(
                        ruleSource: .provided([])
                    )
                ),
                currentDirectory: URL(
                    fileURLWithPath: "/workspace",
                    isDirectory: true
                ),
                loggingEnvironment: environment,
                loggingSink: { sink.append($0) }
            )
        )

        return try waitForCLIResult {
            await cli.run(arguments: arguments)
        }
    }
}

private final class LogTextSink: @unchecked Sendable {
    private let lock = NSLock()
    private var storedValues: [String] = []

    var values: [String] {
        lock.lock()
        defer { lock.unlock() }
        return storedValues
    }

    func append(_ value: String) {
        lock.lock()
        storedValues.append(value)
        lock.unlock()
    }
}
