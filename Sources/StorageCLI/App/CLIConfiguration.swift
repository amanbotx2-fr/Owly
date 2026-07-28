import ArgumentParser

/// Terminal color-selection policies supported by the CLI framework.
public enum ColorMode: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Select color based on the output environment.
    case automatic

    /// Always request styled output.
    case always

    /// Never request styled output.
    case never
}

extension ColorMode: ExpressibleByArgument {}

/// Diagnostic verbosity levels supported by the CLI framework.
public enum Verbosity: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Suppress nonessential output.
    case quiet

    /// Emit normal command output.
    case normal

    /// Include additional diagnostic context.
    case verbose
}

/// Immutable presentation configuration shared by all commands.
public struct CLIConfiguration: Codable, Equatable, Hashable, Sendable {
    /// The selected response representation.
    public let outputFormat: OutputFormat

    /// The selected terminal color policy.
    public let colorMode: ColorMode

    /// The selected diagnostic verbosity.
    public let verbosity: Verbosity

    /// Whether machine-readable output should use human-friendly indentation.
    public let prettyPrinted: Bool

    /// Creates immutable command presentation configuration.
    public init(
        outputFormat: OutputFormat = .terminal,
        colorMode: ColorMode = .automatic,
        verbosity: Verbosity = .normal,
        prettyPrinted: Bool = false
    ) {
        self.outputFormat = outputFormat
        self.colorMode = colorMode
        self.verbosity = verbosity
        self.prettyPrinted = prettyPrinted
    }
}

struct GlobalOptions: ParsableArguments {
    @Option(name: .long, help: "Select terminal or JSON output.")
    var output: OutputFormat?

    @Flag(name: .long, help: "Use JSON output.")
    var json = false

    @Flag(name: .long, help: "Indent machine-readable output.")
    var pretty = false

    @Option(name: .long, help: "Select automatic, always, or never color output.")
    var color: ColorMode?

    @Flag(name: .customLong("no-color"), help: "Disable terminal colors.")
    var noColor = false

    @Flag(name: .long, help: "Include additional diagnostic output.")
    var verbose = false

    @Flag(name: .long, help: "Suppress nonessential output.")
    var quiet = false

    mutating func validate() throws {
        if verbose && quiet {
            throw ValidationError("--verbose and --quiet cannot be used together.")
        }
        if json, let output, output != .json {
            throw ValidationError("--json cannot be combined with --output terminal.")
        }
        if noColor, let color, color != .never {
            throw ValidationError("--no-color cannot be combined with --color \(color.rawValue).")
        }
    }

    func configuration(overriding defaults: CLIConfiguration) -> CLIConfiguration {
        let outputFormat = json ? OutputFormat.json : output ?? defaults.outputFormat
        let verbosity: Verbosity

        if verbose {
            verbosity = .verbose
        } else if quiet {
            verbosity = .quiet
        } else {
            verbosity = defaults.verbosity
        }

        return CLIConfiguration(
            outputFormat: outputFormat,
            colorMode: noColor ? .never : color ?? defaults.colorMode,
            verbosity: verbosity,
            prettyPrinted: pretty || defaults.prettyPrinted
        )
    }
}
