import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class ConfigurationSystemTests: XCTestCase {
    func testMissingFileUsesCompleteBuiltInDefaults() {
        let reader = ConfigurationReaderStub(result: .missing)
        let state = ConfigurationLoader(reader: reader).load(
            from: URL(fileURLWithPath: "/tmp/missing-config.yaml")
        )

        XCTAssertEqual(state.configuration, ConfigurationDefaults.configuration)
        XCTAssertFalse(state.fileExists)
        XCTAssertTrue(state.isValid)
        XCTAssertEqual(reader.readCount, 1)
        XCTAssertEqual(
            state.fileURL.path,
            "/tmp/missing-config.yaml"
        )
    }

    func testDefaultPathIsXDGCompatible() {
        XCTAssertEqual(
            ConfigurationLoader.defaultURL(
                homeDirectory: URL(fileURLWithPath: "/Users/example", isDirectory: true)
            ).path,
            "/Users/example/.config/owly/config.yaml"
        )
    }

    func testUnreadableAndInvalidUTF8FilesRemainTypedAndNonfatal() {
        let unreadable = ConfigurationLoader(
            reader: ConfigurationReaderStub(result: .unreadable)
        ).load(from: URL(fileURLWithPath: "/tmp/unreadable.yaml"))
        let invalidUTF8 = ConfigurationLoader(
            reader: ConfigurationReaderStub(result: .contents(Data([0xFF])))
        ).load(from: URL(fileURLWithPath: "/tmp/invalid.yaml"))

        XCTAssertEqual(unreadable.errors.map(\.code), [.unreadableFile])
        XCTAssertEqual(invalidUTF8.errors.map(\.code), [.malformedYAML])
        XCTAssertEqual(unreadable.configuration, ConfigurationDefaults.configuration)
    }

    func testNestedYAMLResolvesAllSupportedTypes() throws {
        let state = load(
            """
            theme: dark
            report:
              default: html
              html:
                theme: light
                open: true
            output:
              color: never
              progress: false
              unicode: false
              timestamps: true
            logging:
              level: trace
            analytics:
              enabled: false
              applicationLimit: 42
            explain:
              verbose: true
            packs:
              enabled: false
            customRules:
              enabled: false
            validation:
              strict: false
            """
        )

        XCTAssertTrue(state.isValid, state.diagnostics.map(\.message).joined(separator: "\n"))
        XCTAssertEqual(state.configuration.theme, .dark)
        XCTAssertEqual(state.configuration.report.defaultFormat, .html)
        XCTAssertEqual(state.configuration.report.html.theme, .light)
        XCTAssertTrue(state.configuration.report.html.open)
        XCTAssertEqual(state.configuration.output.color, .never)
        XCTAssertFalse(state.configuration.output.progress)
        XCTAssertFalse(state.configuration.output.unicode)
        XCTAssertTrue(state.configuration.output.timestamps)
        XCTAssertEqual(state.configuration.logging.level, .trace)
        XCTAssertFalse(state.configuration.analytics.enabled)
        XCTAssertEqual(state.configuration.analytics.applicationLimit, 42)
        XCTAssertTrue(state.configuration.explain.verbose)
        XCTAssertFalse(state.configuration.ruleSources.packsEnabled)
        XCTAssertFalse(state.configuration.ruleSources.customRulesEnabled)
        XCTAssertFalse(state.configuration.ruleSources.strictValidation)
    }

    func testMalformedYAMLDuplicateKeysWrongTypesAndInvalidValuesAreErrors() {
        let malformed = load("theme dark")
        let duplicate = load("theme: dark\ntheme: light")
        let invalid = load(
            """
            theme: neon
            output:
              progress: sometimes
            analytics:
              applicationLimit: 0
            """
        )

        XCTAssertEqual(malformed.errors.map(\.code), [.malformedYAML])
        XCTAssertEqual(duplicate.errors.map(\.code), [.duplicateKey])
        XCTAssertEqual(
            Set(invalid.errors.map(\.code)),
            Set([.invalidEnum, .invalidType, .invalidValue])
        )
    }

    func testUnknownSectionAndKeyAreOrderedWarnings() {
        let state = load(
            """
            theme: auto
            output:
              future: true
            futureSection:
              enabled: true
            """
        )

        XCTAssertTrue(state.isValid)
        XCTAssertEqual(state.warnings.map(\.code), [.unknownKey, .unknownSection])
        XCTAssertEqual(state.warnings.map(\.line), [3, 4])
    }

    func testEnvironmentOverridesFileAndInvalidEnvironmentDoesNotReplaceFile() {
        let source = "theme: light\nlogging:\n  level: warning\noutput:\n  progress: true"
        let valid = load(
            source,
            environment: [
                "OWLY_THEME": "dark",
                "OWLY_LOG_LEVEL": "debug",
                "OWLY_REPORT_THEME": "light",
                "OWLY_PROGRESS": "off",
                "OWLY_COLOR": "always",
            ]
        )
        let invalid = load(source, environment: ["OWLY_THEME": "neon"])

        XCTAssertEqual(valid.configuration.theme, .dark)
        XCTAssertEqual(valid.configuration.report.html.theme, .light)
        XCTAssertEqual(valid.configuration.logging.level, .debug)
        XCTAssertFalse(valid.configuration.output.progress)
        XCTAssertEqual(valid.configuration.output.color, .always)
        XCTAssertEqual(invalid.configuration.theme, .light)
        XCTAssertEqual(invalid.errors.map(\.code), [.invalidEnvironment])
    }

    func testCommandLineFlagsOverrideResolvedEnvironmentAndFileValues() throws {
        let state = load(
            "output:\n  color: never\nlogging:\n  level: warning",
            environment: ["OWLY_COLOR": "always", "OWLY_LOG_LEVEL": "trace"]
        )
        let command = try XCTUnwrap(
            try OwlyCommand.parseAsRoot(["version", "--no-color", "--verbose"])
                as? VersionCommand
        )
        let resolved = command.globalOptions.configuration(
            overriding: state.configuration.cliDefaults
        )

        XCTAssertEqual(resolved.colorMode, .never)
        XCTAssertEqual(resolved.logLevel, .trace)
        XCTAssertEqual(resolved.verbosity, .verbose)
    }

    func testCanonicalSerializationRoundTripsDeterministically() throws {
        let document = ConfigurationDefaults.document
            .setting(.string("dark"), for: "theme")
            .setting(.integer(25), for: "analytics.applicationLimit")
        let first = ConfigurationSerializer().serialize(document)
        let second = ConfigurationSerializer().serialize(document)
        let parsed = try ConfigurationYAMLParser().parse(first)

        XCTAssertEqual(first, second)
        XCTAssertEqual(parsed.values, document.values)
        XCTAssertTrue(first.hasPrefix("theme: dark\nreport:"))
    }

    func testPersistentOutputPreferencesControlProgressAndUnicode() throws {
        let state = load("output:\n  progress: false\n  unicode: false")
        let context = CLIContext(
            configuration: state.configuration.cliDefaults,
            engine: StorageEngine(
                configuration: StorageEngineConfiguration(ruleSource: .provided([]))
            ),
            currentDirectory: URL(fileURLWithPath: "/tmp", isDirectory: true),
            persistentConfiguration: state
        )
        let rendered = try TerminalPrinter(colorMode: .never, unicode: false).render(
            OutputDocument(status: .success, message: "✓ Safe\n⚠ Review\n• Item")
        )

        XCTAssertTrue(context.progressWriter is SilentScanProgressWriter)
        XCTAssertEqual(rendered, "OK Safe\n! Review\n- Item")
    }

    func testRuleSourcePreferencesAreAppliedOnlyDuringStartupComposition() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(
            "OwlyConfigurationSources-\(UUID().uuidString)",
            isDirectory: true
        )
        let custom = root.appendingPathComponent("rules", isDirectory: true)
        let packs = root.appendingPathComponent("packs", isDirectory: true)
        try FileManager.default.createDirectory(at: custom, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try Data(
            """
            id: configured-custom-rule
            match:
              path: /configured/cache
            recommendation: safe
            """.utf8
        ).write(to: custom.appendingPathComponent("custom.yaml"))

        let enabled = load("packs:\n  enabled: false\ncustomRules:\n  enabled: true")
        let disabled = load("packs:\n  enabled: false\ncustomRules:\n  enabled: false")
        let factory = ConfiguredStorageEngineFactory()
        let enabledReport = try factory.make(
            configuration: enabled.configuration,
            homeDirectory: root,
            customRulesDirectory: custom,
            rulePacksDirectory: packs
        ).ruleRuntimeReport()
        let disabledReport = try factory.make(
            configuration: disabled.configuration,
            homeDirectory: root,
            customRulesDirectory: custom,
            rulePacksDirectory: packs
        ).ruleRuntimeReport()

        XCTAssertEqual(enabledReport.customRuleCount, 1)
        XCTAssertEqual(disabledReport.customRuleCount, 0)
        XCTAssertEqual(enabledReport.packReport?.installedPackCount, 0)
        XCTAssertGreaterThan(enabledReport.builtInRuleCount, 0)
    }

    func testImmutableStateSupportsConcurrentReads() async {
        let state = load("theme: dark\nanalytics:\n  applicationLimit: 25")
        let values = await withTaskGroup(of: String.self, returning: [String].self) { group in
            for _ in 0..<100 {
                group.addTask {
                    "\(state.configuration.theme.rawValue):\(state.configuration.analytics.applicationLimit)"
                }
            }
            var values: [String] = []
            for await value in group {
                values.append(value)
            }
            return values
        }

        XCTAssertEqual(Set(values), ["dark:25"])
        XCTAssertEqual(values.count, 100)
    }
}

private extension ConfigurationSystemTests {
    func load(
        _ source: String,
        environment: [String: String] = [:]
    ) -> ConfigurationState {
        ConfigurationLoader(
            reader: ConfigurationReaderStub(result: .contents(Data(source.utf8)))
        ).load(
            from: URL(fileURLWithPath: "/tmp/owly-config-tests/config.yaml"),
            environment: environment
        )
    }

}

private final class ConfigurationReaderStub: ConfigurationFileReader, @unchecked Sendable {
    let result: ConfigurationFileReadResult
    private let lock = NSLock()
    private var count = 0

    init(result: ConfigurationFileReadResult) {
        self.result = result
    }

    var readCount: Int {
        lock.withLock { count }
    }

    func read(at _: URL) -> ConfigurationFileReadResult {
        lock.withLock { count += 1 }
        return result
    }
}
