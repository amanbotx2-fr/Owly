import StorageCore

/// Immutable dependencies and presentation preferences shared by parsed commands.
public struct CLIContext: Sendable {
    /// Command presentation configuration.
    public let configuration: CLIConfiguration

    /// The only StorageCore entrypoint available to CLI commands.
    public let engine: StorageEngine

    /// The renderer selected for the configured output format.
    public let outputWriter: any OutputWriter

    /// Creates a command context and selects its renderer.
    public init(
        configuration: CLIConfiguration = CLIConfiguration(),
        engine: StorageEngine = StorageEngine()
    ) {
        self.configuration = configuration
        self.engine = engine
        outputWriter = Self.writer(for: configuration)
    }

    /// Creates a command context with an explicitly supplied renderer.
    public init(
        configuration: CLIConfiguration,
        engine: StorageEngine,
        outputWriter: any OutputWriter
    ) {
        self.configuration = configuration
        self.engine = engine
        self.outputWriter = outputWriter
    }

    func replacingConfiguration(_ configuration: CLIConfiguration) -> CLIContext {
        CLIContext(
            configuration: configuration,
            engine: engine
        )
    }

    private static func writer(for configuration: CLIConfiguration) -> any OutputWriter {
        switch configuration.outputFormat {
        case .terminal:
            TerminalPrinter(colorMode: configuration.colorMode)
        case .json:
            JSONPrinter()
        }
    }
}
