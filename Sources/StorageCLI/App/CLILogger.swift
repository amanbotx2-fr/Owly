import Foundation

/// Structured diagnostic levels supported by Owly's internal logger.
public enum LogLevel: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// A command or dependency failed.
    case error

    /// A recoverable condition deserves attention.
    case warning

    /// A high-level lifecycle event occurred.
    case info

    /// Diagnostic command context useful during troubleshooting.
    case debug

    /// Fine-grained execution context intended for development.
    case trace

    fileprivate var priority: Int {
        switch self {
        case .error:
            0
        case .warning:
            1
        case .info:
            2
        case .debug:
            3
        case .trace:
            4
        }
    }
}

/// Optional deterministic logging that never changes command response documents.
public struct CLILogger: Sendable {
    /// The least severe diagnostic level emitted by this logger.
    public let minimumLevel: LogLevel

    /// Whether this logger accepts any messages.
    public let isEnabled: Bool

    private let sink: @Sendable (String) -> Void
    private let includeTimestamps: Bool
    private let currentDate: @Sendable () -> Date

    /// Creates a structured logger with an injectable destination.
    public init(
        minimumLevel: LogLevel = .error,
        isEnabled: Bool = true,
        includeTimestamps: Bool = false,
        currentDate: @escaping @Sendable () -> Date = { Date() },
        sink: @escaping @Sendable (String) -> Void = CLILogger.standardErrorSink
    ) {
        self.minimumLevel = minimumLevel
        self.isEnabled = isEnabled
        self.includeTimestamps = includeTimestamps
        self.currentDate = currentDate
        self.sink = sink
    }

    /// Emits one deterministic event when its level is enabled.
    public func log(
        _ level: LogLevel,
        _ event: String,
        metadata: [String: String] = [:]
    ) {
        guard
            isEnabled,
            level.priority <= minimumLevel.priority
        else {
            return
        }

        var parts: [String] = []
        if includeTimestamps {
            parts.append("[\(ISO8601DateFormatter().string(from: currentDate()))]")
        }
        parts.append(contentsOf: ["[\(level.rawValue)]", sanitized(event)])
        parts.append(
            contentsOf: metadata.keys.sorted().map { key in
                "\(sanitized(key))=\(sanitized(metadata[key] ?? ""))"
            }
        )
        sink(parts.joined(separator: " "))
    }

    static func configured(
        for configuration: CLIConfiguration,
        environment: [String: String],
        currentDate: @escaping @Sendable () -> Date,
        sink: @escaping @Sendable (String) -> Void
    ) -> CLILogger {
        guard configuration.outputFormat == .terminal else {
            return CLILogger(
                minimumLevel: .error,
                isEnabled: false,
                currentDate: currentDate,
                sink: sink
            )
        }

        let environmentLevel = environment["OWLY_LOG_LEVEL"]
            .flatMap { LogLevel(rawValue: $0.lowercased()) }
        let defaultLevel: LogLevel =
            configuration.verbosity == .verbose
            ? .debug
            : configuration.logLevel

        return CLILogger(
            minimumLevel: configuration.verbosity == .verbose
                ? defaultLevel
                : environmentLevel ?? defaultLevel,
            includeTimestamps: configuration.timestamps,
            currentDate: currentDate,
            sink: sink
        )
    }

    static func configurationError(
        environment: [String: String]
    ) -> CLIError? {
        guard
            let value = environment["OWLY_LOG_LEVEL"],
            LogLevel(rawValue: value.lowercased()) == nil
        else {
            return nil
        }

        return .invalidConfiguration(
            message:
                "OWLY_LOG_LEVEL '\(value)' is unsupported. "
                + "Use error, warning, info, debug, or trace."
        )
    }

    /// A newline-terminated standard-error destination used by the production CLI.
    public static let standardErrorSink: @Sendable (String) -> Void = { message in
        let text = message.hasSuffix("\n") ? message : message + "\n"
        try? FileHandle.standardError.write(contentsOf: Data(text.utf8))
    }

    private func sanitized(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\r", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
    }
}
