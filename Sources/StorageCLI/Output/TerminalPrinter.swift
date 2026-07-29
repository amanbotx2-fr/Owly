/// Renders concise human-readable command output.
public struct TerminalPrinter: OutputWriter, Sendable {
    /// The color preference applied to semantic terminal documents.
    public let colorMode: ColorMode

    private let capabilities: TerminalCapabilities

    /// The terminal output format.
    public var format: OutputFormat {
        .terminal
    }

    /// Creates a terminal renderer with a caller-selected color preference.
    public init(
        colorMode: ColorMode = .automatic,
        standardOutputIsTerminal: Bool? = nil,
        standardErrorIsTerminal: Bool? = nil
    ) {
        self.colorMode = colorMode
        let currentCapabilities = TerminalCapabilities.current
        capabilities = TerminalCapabilities(
            standardOutputIsTerminal: standardOutputIsTerminal
                ?? currentCapabilities.standardOutputIsTerminal,
            standardErrorIsTerminal: standardErrorIsTerminal
                ?? currentCapabilities.standardErrorIsTerminal
        )
    }

    /// Renders semantic styling when the destination supports it.
    public func render(_ document: OutputDocument) throws -> String {
        guard
            document.fields["command"] != "report"
                || document.message.hasPrefix("Owly Report")
        else {
            return document.message
        }

        return TerminalStyler(
            isEnabled: colorsEnabled(for: document.status)
        ).render(document.message)
    }

    private func colorsEnabled(for status: OutputDocument.Status) -> Bool {
        switch colorMode {
        case .always:
            true
        case .never:
            false
        case .automatic:
            status == .success
                ? capabilities.standardOutputIsTerminal
                : capabilities.standardErrorIsTerminal
        }
    }
}
