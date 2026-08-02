import Foundation
import StorageCore

extension CLIContext {
    func analyze(
        path: URL,
        cancellation: ScannerCancellation = ScannerCancellation(),
        progress: ScannerProgressHandler? = nil
    ) async throws -> StorageAnalysis {
        try await storageEngineProvider.resolve().analyze(
            path: path,
            cancellation: cancellation,
            progress: progress
        )
    }

    func ruleRuntimeReport() throws -> RuleRuntimeReport {
        try storageEngineProvider.resolve().ruleRuntimeReport()
    }

    static func loadingPersistentConfiguration(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> CLIContext {
        let state = ConfigurationLoader().load(
            from: ConfigurationLoader.defaultURL(homeDirectory: homeDirectory),
            environment: environment
        )
        let configuredEngine = ConfiguredStorageEngineFactory().make(
            configuration: state.configuration,
            homeDirectory: homeDirectory
        )
        return CLIContext(
            configuration: state.configuration.cliDefaults,
            storageEngineProvider: StorageEngineProvider(configuredEngine: configuredEngine),
            outputWriter: writer(
                for: state.configuration.cliDefaults,
                unicode: state.configuration.output.unicode
            ),
            currentDirectory: URL(
                fileURLWithPath: FileManager.default.currentDirectoryPath,
                isDirectory: true
            ),
            homeDirectory: homeDirectory,
            currentDate: { Date() },
            progressWriter: TerminalScanProgressWriter(),
            cleanupFileSystem: NativeCleanupFileSystem(),
            reportFileWriter: NativeReportFileWriter(),
            reportOpener: NativeReportOpener(),
            persistentConfiguration: state,
            configurationStore: NativeConfigurationStore(),
            configurationEditor: NativeConfigurationEditor(),
            loggingEnvironment: [:],
            loggingSink: CLILogger.standardErrorSink
        )
    }

    static func defaultConfigurationState(homeDirectory: URL) -> ConfigurationState {
        ConfigurationState(
            configuration: ConfigurationDefaults.configuration,
            document: ConfigurationDocument(),
            fileURL: ConfigurationLoader.defaultURL(homeDirectory: homeDirectory),
            fileExists: false,
            diagnostics: [],
            loadedFileCount: 0
        )
    }

    static func writer(for configuration: CLIConfiguration) -> any OutputWriter {
        writer(
            for: configuration,
            unicode: ConfigurationDefaults.configuration.output.unicode
        )
    }

    static func writer(
        for configuration: CLIConfiguration,
        unicode: Bool
    ) -> any OutputWriter {
        switch configuration.outputFormat {
        case .terminal:
            TerminalPrinter(colorMode: configuration.colorMode, unicode: unicode)
        case .json:
            JSONPrinter(prettyPrinted: configuration.prettyPrinted)
        }
    }
}
