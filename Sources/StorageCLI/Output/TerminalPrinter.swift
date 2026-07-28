/// Renders concise human-readable command output.
public struct TerminalPrinter: OutputWriter, Sendable {
    /// The color preference retained for future styled terminal documents.
    public let colorMode: ColorMode

    /// The terminal output format.
    public var format: OutputFormat {
        .terminal
    }

    /// Creates a terminal renderer with a caller-selected color preference.
    public init(colorMode: ColorMode = .automatic) {
        self.colorMode = colorMode
    }

    /// Returns the document's human-readable message without adding process-level newlines.
    public func render(_ document: OutputDocument) throws -> String {
        document.message
    }
}
