import Foundation
import StorageCore

/// Immutable dependencies and presentation preferences shared by parsed commands.
public struct CLIContext: Sendable {
    /// Command presentation configuration.
    public let configuration: CLIConfiguration

    /// The lazily initialized StorageCore entrypoint available to analysis commands.
    public var engine: StorageEngine {
        storageEngineProvider.resolve().storageEngine
    }

    /// The renderer selected for the configured output format.
    public let outputWriter: any OutputWriter

    /// Optional structured diagnostics selected from verbosity and environment configuration.
    public let logger: CLILogger

    /// The current working directory used when a command omits its path.
    public let currentDirectory: URL

    /// The user home directory used for conventional Owly configuration paths.
    public let homeDirectory: URL

    /// The immutable persistent configuration snapshot loaded at startup.
    let persistentConfiguration: ConfigurationState

    /// A clock used for command-level timing.
    public let currentDate: @Sendable () -> Date

    let cleanupFileSystem: any CleanupFileSystem
    let reportFileWriter: any ReportFileWriter
    let reportOpener: any ReportOpener
    let configurationStore: any ConfigurationStore
    let configurationEditor: any ConfigurationEditor
    private let terminalProgressWriter: any ScanProgressWriter
    private let loggingEnvironment: [String: String]
    private let loggingSink: @Sendable (String) -> Void
    let storageEngineProvider: StorageEngineProvider
    let loggingConfigurationError: CLIError?

    /// The progress writer selected for the current output format and verbosity.
    public var progressWriter: any ScanProgressWriter {
        guard
            configuration.outputFormat == .terminal,
            configuration.verbosity != .quiet
                && persistentConfiguration.configuration.output.progress
        else {
            return SilentScanProgressWriter()
        }
        return terminalProgressWriter
    }

    /// Creates a command context and selects its renderer.
    public init(
        configuration: CLIConfiguration = CLIConfiguration(),
        currentDirectory: URL = URL(
            fileURLWithPath: FileManager.default.currentDirectoryPath,
            isDirectory: true
        ),
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        currentDate: @escaping @Sendable () -> Date = { Date() },
        progressWriter: any ScanProgressWriter = TerminalScanProgressWriter()
    ) {
        let loggingEnvironment = ProcessInfo.processInfo.environment
        let state = Self.defaultConfigurationState(homeDirectory: homeDirectory)
        self.init(
            configuration: configuration,
            storageEngineProvider: StorageEngineProvider { StorageEngine() },
            outputWriter: Self.writer(for: configuration),
            currentDirectory: currentDirectory,
            homeDirectory: homeDirectory,
            currentDate: currentDate,
            progressWriter: progressWriter,
            cleanupFileSystem: NativeCleanupFileSystem(),
            reportFileWriter: NativeReportFileWriter(),
            reportOpener: NativeReportOpener(),
            persistentConfiguration: state,
            configurationStore: NativeConfigurationStore(),
            configurationEditor: NativeConfigurationEditor(),
            loggingEnvironment: loggingEnvironment,
            loggingSink: CLILogger.standardErrorSink
        )
    }

    /// Creates a command context with an eagerly supplied engine façade.
    public init(
        configuration: CLIConfiguration = CLIConfiguration(),
        engine: StorageEngine,
        currentDirectory: URL = URL(
            fileURLWithPath: FileManager.default.currentDirectoryPath,
            isDirectory: true
        ),
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        currentDate: @escaping @Sendable () -> Date = { Date() },
        progressWriter: any ScanProgressWriter = TerminalScanProgressWriter()
    ) {
        let loggingEnvironment = ProcessInfo.processInfo.environment
        let state = Self.defaultConfigurationState(homeDirectory: homeDirectory)
        self.init(
            configuration: configuration,
            storageEngineProvider: StorageEngineProvider(engine: engine),
            outputWriter: Self.writer(for: configuration),
            currentDirectory: currentDirectory,
            homeDirectory: homeDirectory,
            currentDate: currentDate,
            progressWriter: progressWriter,
            cleanupFileSystem: NativeCleanupFileSystem(),
            reportFileWriter: NativeReportFileWriter(),
            reportOpener: NativeReportOpener(),
            persistentConfiguration: state,
            configurationStore: NativeConfigurationStore(),
            configurationEditor: NativeConfigurationEditor(),
            loggingEnvironment: loggingEnvironment,
            loggingSink: CLILogger.standardErrorSink
        )
    }

    /// Creates a command context with an explicitly supplied renderer.
    public init(
        configuration: CLIConfiguration,
        engine: StorageEngine,
        outputWriter: any OutputWriter,
        currentDirectory: URL = URL(
            fileURLWithPath: FileManager.default.currentDirectoryPath,
            isDirectory: true
        ),
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        currentDate: @escaping @Sendable () -> Date = { Date() },
        progressWriter: any ScanProgressWriter = TerminalScanProgressWriter()
    ) {
        let loggingEnvironment = ProcessInfo.processInfo.environment
        let state = Self.defaultConfigurationState(homeDirectory: homeDirectory)
        self.init(
            configuration: configuration,
            storageEngineProvider: StorageEngineProvider(engine: engine),
            outputWriter: outputWriter,
            currentDirectory: currentDirectory,
            homeDirectory: homeDirectory,
            currentDate: currentDate,
            progressWriter: progressWriter,
            cleanupFileSystem: NativeCleanupFileSystem(),
            reportFileWriter: NativeReportFileWriter(),
            reportOpener: NativeReportOpener(),
            persistentConfiguration: state,
            configurationStore: NativeConfigurationStore(),
            configurationEditor: NativeConfigurationEditor(),
            loggingEnvironment: loggingEnvironment,
            loggingSink: CLILogger.standardErrorSink
        )
    }

    init(
        configuration: CLIConfiguration,
        engine: StorageEngine,
        currentDirectory: URL,
        currentDate: @escaping @Sendable () -> Date = { Date() },
        progressWriter: any ScanProgressWriter = SilentScanProgressWriter(),
        cleanupFileSystem: any CleanupFileSystem = NativeCleanupFileSystem(),
        reportFileWriter: any ReportFileWriter = NativeReportFileWriter(),
        reportOpener: any ReportOpener = NativeReportOpener(),
        loggingEnvironment: [String: String] = [:],
        loggingSink: @escaping @Sendable (String) -> Void = { _ in },
        persistentConfiguration: ConfigurationState? = nil,
        configurationStore: any ConfigurationStore = NativeConfigurationStore(),
        configurationEditor: any ConfigurationEditor = NativeConfigurationEditor()
    ) {
        self.init(
            configuration: configuration,
            storageEngineProvider: StorageEngineProvider(engine: engine),
            outputWriter: Self.writer(for: configuration),
            currentDirectory: currentDirectory,
            homeDirectory: FileManager.default.homeDirectoryForCurrentUser,
            currentDate: currentDate,
            progressWriter: progressWriter,
            cleanupFileSystem: cleanupFileSystem,
            reportFileWriter: reportFileWriter,
            reportOpener: reportOpener,
            persistentConfiguration: persistentConfiguration
                ?? Self.defaultConfigurationState(
                    homeDirectory: FileManager.default.homeDirectoryForCurrentUser
                ),
            configurationStore: configurationStore,
            configurationEditor: configurationEditor,
            loggingEnvironment: loggingEnvironment,
            loggingSink: loggingSink
        )
    }

    init(
        configuration: CLIConfiguration,
        engineFactory: @escaping @Sendable () -> StorageEngine,
        currentDirectory: URL,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        loggingEnvironment: [String: String] = [:],
        loggingSink: @escaping @Sendable (String) -> Void = { _ in }
    ) {
        self.init(
            configuration: configuration,
            storageEngineProvider: StorageEngineProvider(factory: engineFactory),
            outputWriter: Self.writer(for: configuration),
            currentDirectory: currentDirectory,
            homeDirectory: homeDirectory,
            currentDate: { Date() },
            progressWriter: SilentScanProgressWriter(),
            cleanupFileSystem: NativeCleanupFileSystem(),
            reportFileWriter: NativeReportFileWriter(),
            reportOpener: NativeReportOpener(),
            persistentConfiguration: Self.defaultConfigurationState(homeDirectory: homeDirectory),
            configurationStore: NativeConfigurationStore(),
            configurationEditor: NativeConfigurationEditor(),
            loggingEnvironment: loggingEnvironment,
            loggingSink: loggingSink
        )
    }

    func replacingConfiguration(_ configuration: CLIConfiguration) -> CLIContext {
        CLIContext(
            configuration: configuration,
            storageEngineProvider: storageEngineProvider,
            outputWriter: Self.writer(
                for: configuration,
                unicode: persistentConfiguration.configuration.output.unicode
            ),
            currentDirectory: currentDirectory,
            homeDirectory: homeDirectory,
            currentDate: currentDate,
            progressWriter: terminalProgressWriter,
            cleanupFileSystem: cleanupFileSystem,
            reportFileWriter: reportFileWriter,
            reportOpener: reportOpener,
            persistentConfiguration: persistentConfiguration,
            configurationStore: configurationStore,
            configurationEditor: configurationEditor,
            loggingEnvironment: loggingEnvironment,
            loggingSink: loggingSink
        )
    }

    init(
        configuration: CLIConfiguration,
        storageEngineProvider: StorageEngineProvider,
        outputWriter: any OutputWriter,
        currentDirectory: URL,
        homeDirectory: URL,
        currentDate: @escaping @Sendable () -> Date,
        progressWriter: any ScanProgressWriter,
        cleanupFileSystem: any CleanupFileSystem,
        reportFileWriter: any ReportFileWriter,
        reportOpener: any ReportOpener,
        persistentConfiguration: ConfigurationState,
        configurationStore: any ConfigurationStore,
        configurationEditor: any ConfigurationEditor,
        loggingEnvironment: [String: String],
        loggingSink: @escaping @Sendable (String) -> Void
    ) {
        self.configuration = configuration
        self.storageEngineProvider = storageEngineProvider
        self.outputWriter = outputWriter
        logger = CLILogger.configured(
            for: configuration,
            environment: loggingEnvironment,
            currentDate: currentDate,
            sink: loggingSink
        )
        loggingConfigurationError = CLILogger.configurationError(
            environment: loggingEnvironment
        )
        self.currentDirectory = currentDirectory.standardizedFileURL
        self.homeDirectory = homeDirectory.standardizedFileURL
        self.currentDate = currentDate
        self.cleanupFileSystem = cleanupFileSystem
        self.reportFileWriter = reportFileWriter
        self.reportOpener = reportOpener
        self.persistentConfiguration = persistentConfiguration
        self.configurationStore = configurationStore
        self.configurationEditor = configurationEditor
        terminalProgressWriter = progressWriter
        self.loggingEnvironment = loggingEnvironment
        self.loggingSink = loggingSink
    }

}
