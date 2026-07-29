import Foundation
import StorageCore

/// Immutable dependencies and presentation preferences shared by parsed commands.
public struct CLIContext: Sendable {
    /// Command presentation configuration.
    public let configuration: CLIConfiguration

    /// The only StorageCore entrypoint available to CLI commands.
    public let engine: StorageEngine

    /// The renderer selected for the configured output format.
    public let outputWriter: any OutputWriter

    /// Optional structured diagnostics selected from verbosity and environment configuration.
    public let logger: CLILogger

    /// The current working directory used when a command omits its path.
    public let currentDirectory: URL

    /// A clock used for command-level timing.
    public let currentDate: @Sendable () -> Date

    let cleanupFileSystem: any CleanupFileSystem
    let reportFileWriter: any ReportFileWriter
    private let terminalProgressWriter: any ScanProgressWriter
    private let loggingEnvironment: [String: String]
    private let loggingSink: @Sendable (String) -> Void
    let loggingConfigurationError: CLIError?

    /// The progress writer selected for the current output format and verbosity.
    public var progressWriter: any ScanProgressWriter {
        guard
            configuration.outputFormat == .terminal,
            configuration.verbosity != .quiet
        else {
            return SilentScanProgressWriter()
        }
        return terminalProgressWriter
    }

    /// Creates a command context and selects its renderer.
    public init(
        configuration: CLIConfiguration = CLIConfiguration(),
        engine: StorageEngine = StorageEngine(),
        currentDirectory: URL = URL(
            fileURLWithPath: FileManager.default.currentDirectoryPath,
            isDirectory: true
        ),
        currentDate: @escaping @Sendable () -> Date = { Date() },
        progressWriter: any ScanProgressWriter = TerminalScanProgressWriter()
    ) {
        self.configuration = configuration
        self.engine = engine
        outputWriter = Self.writer(for: configuration)
        let loggingEnvironment = ProcessInfo.processInfo.environment
        self.loggingEnvironment = loggingEnvironment
        loggingSink = CLILogger.standardErrorSink
        logger = CLILogger.configured(
            for: configuration,
            environment: loggingEnvironment,
            sink: CLILogger.standardErrorSink
        )
        loggingConfigurationError = CLILogger.configurationError(
            environment: loggingEnvironment
        )
        self.currentDirectory = currentDirectory.standardizedFileURL
        self.currentDate = currentDate
        cleanupFileSystem = NativeCleanupFileSystem()
        reportFileWriter = NativeReportFileWriter()
        terminalProgressWriter = progressWriter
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
        currentDate: @escaping @Sendable () -> Date = { Date() },
        progressWriter: any ScanProgressWriter = TerminalScanProgressWriter()
    ) {
        self.configuration = configuration
        self.engine = engine
        self.outputWriter = outputWriter
        let loggingEnvironment = ProcessInfo.processInfo.environment
        self.loggingEnvironment = loggingEnvironment
        loggingSink = CLILogger.standardErrorSink
        logger = CLILogger.configured(
            for: configuration,
            environment: loggingEnvironment,
            sink: CLILogger.standardErrorSink
        )
        loggingConfigurationError = CLILogger.configurationError(
            environment: loggingEnvironment
        )
        self.currentDirectory = currentDirectory.standardizedFileURL
        self.currentDate = currentDate
        cleanupFileSystem = NativeCleanupFileSystem()
        reportFileWriter = NativeReportFileWriter()
        terminalProgressWriter = progressWriter
    }

    init(
        configuration: CLIConfiguration,
        engine: StorageEngine,
        currentDirectory: URL,
        currentDate: @escaping @Sendable () -> Date = { Date() },
        progressWriter: any ScanProgressWriter = SilentScanProgressWriter(),
        cleanupFileSystem: any CleanupFileSystem = NativeCleanupFileSystem(),
        reportFileWriter: any ReportFileWriter = NativeReportFileWriter(),
        loggingEnvironment: [String: String] = [:],
        loggingSink: @escaping @Sendable (String) -> Void = { _ in }
    ) {
        self.configuration = configuration
        self.engine = engine
        outputWriter = Self.writer(for: configuration)
        logger = CLILogger.configured(
            for: configuration,
            environment: loggingEnvironment,
            sink: loggingSink
        )
        loggingConfigurationError = CLILogger.configurationError(
            environment: loggingEnvironment
        )
        self.currentDirectory = currentDirectory.standardizedFileURL
        self.currentDate = currentDate
        self.cleanupFileSystem = cleanupFileSystem
        self.reportFileWriter = reportFileWriter
        terminalProgressWriter = progressWriter
        self.loggingEnvironment = loggingEnvironment
        self.loggingSink = loggingSink
    }

    func replacingConfiguration(_ configuration: CLIConfiguration) -> CLIContext {
        CLIContext(
            configuration: configuration,
            engine: engine,
            currentDirectory: currentDirectory,
            currentDate: currentDate,
            progressWriter: terminalProgressWriter,
            cleanupFileSystem: cleanupFileSystem,
            reportFileWriter: reportFileWriter,
            loggingEnvironment: loggingEnvironment,
            loggingSink: loggingSink
        )
    }

    private static func writer(for configuration: CLIConfiguration) -> any OutputWriter {
        switch configuration.outputFormat {
        case .terminal:
            TerminalPrinter(colorMode: configuration.colorMode)
        case .json:
            JSONPrinter(prettyPrinted: configuration.prettyPrinted)
        }
    }
}
