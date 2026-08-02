import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class ConfigurationCommandTests: XCTestCase {
    func testGetSetUnsetAndResetUseStartupSnapshotWithoutRereading() throws {
        let state = load("theme: light\nreport:\n  default: markdown")
        let store = ConfigurationStoreSpy()
        let cli = makeCLI(state: state, store: store)

        let get = try waitForCLIResult {
            await cli.run(arguments: ["config", "get", "theme"])
        }
        let set = try waitForCLIResult {
            await cli.run(arguments: ["config", "set", "theme", "dark"])
        }
        let unset = try waitForCLIResult {
            await cli.run(arguments: ["config", "unset", "theme"])
        }
        let reset = try waitForCLIResult {
            await cli.run(arguments: ["config", "reset"])
        }

        XCTAssertEqual(get.output, "light")
        XCTAssertEqual(set.exitCode, .success)
        XCTAssertEqual(unset.exitCode, .success)
        XCTAssertEqual(reset.exitCode, .success)
        XCTAssertEqual(store.writes.count, 2)
        XCTAssertEqual(store.writes[0].values["theme"], .string("dark"))
        XCTAssertNil(store.writes[1].values["theme"])
        XCTAssertEqual(store.resetURLs, [state.fileURL])
    }

    func testValidateReturnsUsageOnlyForErrorsAndShowIsDeterministic() throws {
        let invalidState = load("theme: neon")
        let invalidCLI = makeCLI(state: invalidState)
        let validCLI = makeCLI(state: load("theme: dark"))

        let invalid = try waitForCLIResult {
            await invalidCLI.run(arguments: ["config", "validate"])
        }
        let first = try waitForCLIResult {
            await validCLI.run(arguments: ["config", "show"])
        }
        let second = try waitForCLIResult {
            await validCLI.run(arguments: ["config"])
        }

        XCTAssertEqual(invalid.exitCode, .usage)
        XCTAssertTrue(invalid.output.contains("Validation failed"))
        XCTAssertEqual(first, second)
        XCTAssertTrue(first.output.contains("Owly Configuration"))
        XCTAssertTrue(first.output.contains("Dark"))
    }

    func testEditCreatesCanonicalDefaultsAndUsesInjectedEditor() throws {
        let store = ConfigurationStoreSpy()
        let editor = ConfigurationEditorSpy(result: true)
        let state = ConfigurationState(
            configuration: ConfigurationDefaults.configuration,
            document: ConfigurationDocument(),
            fileURL: URL(fileURLWithPath: "/tmp/owly-edit/config.yaml"),
            fileExists: false,
            diagnostics: [],
            loadedFileCount: 0
        )
        let cli = makeCLI(state: state, store: store, editor: editor)

        let result = try waitForCLIResult {
            await cli.run(arguments: ["config", "edit"])
        }

        XCTAssertEqual(result.exitCode, .success)
        XCTAssertEqual(store.writes, [ConfigurationDefaults.document])
        XCTAssertEqual(editor.openedURLs, [state.fileURL])
    }

    func testStoreFailureUsesExistingPermissionExitCode() throws {
        let state = load("theme: light")
        let cli = makeCLI(
            state: state,
            store: FailingConfigurationStore(path: state.fileURL.path)
        )

        let result = try waitForCLIResult {
            await cli.run(arguments: ["config", "set", "theme", "dark"])
        }

        XCTAssertEqual(result.exitCode, .noPermission)
        XCTAssertTrue(result.output.contains("Configuration could not be written"))
        XCTAssertFalse(result.output.contains("NSCocoaErrorDomain"))
    }

    func testMalformedStartupConfigurationBlocksRegularCommandsButRemainsRepairable() throws {
        let cli = makeCLI(state: load("theme: neon"))
        let version = try waitForCLIResult {
            await cli.run(arguments: ["version"])
        }
        let path = try waitForCLIResult {
            await cli.run(arguments: ["config", "path"])
        }

        XCTAssertEqual(version.exitCode, .usage)
        XCTAssertTrue(version.output.contains("Invalid configuration"))
        XCTAssertEqual(path.exitCode, .success)
    }
}

private extension ConfigurationCommandTests {
    func load(_ source: String) -> ConfigurationState {
        ConfigurationLoader(
            reader: ConfigurationCommandReader(result: .contents(Data(source.utf8)))
        ).load(from: URL(fileURLWithPath: "/tmp/owly-config-tests/config.yaml"))
    }

    func makeCLI(
        state: ConfigurationState,
        store: any ConfigurationStore = ConfigurationStoreSpy(),
        editor: any ConfigurationEditor = ConfigurationEditorStub()
    ) -> OwlyCLI {
        OwlyCLI(
            context: CLIContext(
                configuration: state.configuration.cliDefaults,
                engine: StorageEngine(
                    configuration: StorageEngineConfiguration(ruleSource: .provided([]))
                ),
                currentDirectory: URL(fileURLWithPath: "/tmp", isDirectory: true),
                persistentConfiguration: state,
                configurationStore: store,
                configurationEditor: editor
            )
        )
    }
}

private struct ConfigurationCommandReader: ConfigurationFileReader {
    let result: ConfigurationFileReadResult
    func read(at _: URL) -> ConfigurationFileReadResult { result }
}

private final class ConfigurationStoreSpy: ConfigurationStore, @unchecked Sendable {
    private let lock = NSLock()
    private var storedWrites: [ConfigurationDocument] = []
    private var storedResetURLs: [URL] = []

    var writes: [ConfigurationDocument] { lock.withLock { storedWrites } }
    var resetURLs: [URL] { lock.withLock { storedResetURLs } }

    func write(_ document: ConfigurationDocument, to _: URL) throws {
        lock.withLock { storedWrites.append(document) }
    }

    func reset(at url: URL) throws {
        lock.withLock { storedResetURLs.append(url) }
    }
}

private struct ConfigurationEditorStub: ConfigurationEditor {
    func open(_: URL) async -> Bool { true }
}

private final class ConfigurationEditorSpy: ConfigurationEditor, @unchecked Sendable {
    private let lock = NSLock()
    private let result: Bool
    private var storedURLs: [URL] = []

    init(result: Bool) { self.result = result }
    var openedURLs: [URL] { lock.withLock { storedURLs } }

    func open(_ url: URL) async -> Bool {
        lock.withLock { storedURLs.append(url) }
        return result
    }
}

private struct FailingConfigurationStore: ConfigurationStore {
    let path: String

    func write(_: ConfigurationDocument, to _: URL) throws {
        throw ConfigurationStoreError.writeFailed(path)
    }

    func reset(at _: URL) throws {
        throw ConfigurationStoreError.resetFailed(path)
    }
}
