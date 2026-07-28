import Darwin
import Foundation
import StorageCore

/// Receives transient scan progress without coupling commands to a terminal implementation.
public protocol ScanProgressWriter: Sendable {
    /// Displays one immutable progress snapshot.
    func update(_ progress: ScannerProgress)

    /// Removes any transient progress display.
    func finish()
}

/// A thread-safe terminal progress display that rewrites one transient line.
public final class TerminalScanProgressWriter: ScanProgressWriter, @unchecked Sendable {
    private let lock = NSLock()
    private let sink: @Sendable (String) -> Void
    private let isEnabled: Bool
    private let minimumItemDelta: UInt64
    private var hasRendered = false
    private var lastRenderedItems: UInt64 = 0

    /// Creates a terminal progress writer that writes to standard error.
    public convenience init() {
        self.init(
            isEnabled: isatty(STDERR_FILENO) != 0,
            minimumItemDelta: 100
        ) { text in
            try? FileHandle.standardError.write(contentsOf: Data(text.utf8))
        }
    }

    /// Creates a terminal progress writer with an injectable text sink.
    public init(
        minimumItemDelta: UInt64 = 1,
        sink: @escaping @Sendable (String) -> Void
    ) {
        self.isEnabled = true
        self.minimumItemDelta = max(1, minimumItemDelta)
        self.sink = sink
    }

    private init(
        isEnabled: Bool,
        minimumItemDelta: UInt64,
        sink: @escaping @Sendable (String) -> Void
    ) {
        self.isEnabled = isEnabled
        self.minimumItemDelta = minimumItemDelta
        self.sink = sink
    }

    /// Renders deterministic, coalesced progress from monotonic scanner counters.
    public func update(_ progress: ScannerProgress) {
        lock.lock()
        defer { lock.unlock() }

        guard isEnabled else {
            return
        }

        let processedItems = addingWithoutOverflow(
            progress.processedFiles,
            progress.processedFolders
        )
        let shouldRender =
            progress.percentage != nil
            || processedItems
                >= addingWithoutOverflow(
                    lastRenderedItems,
                    minimumItemDelta
                )
        guard shouldRender else {
            return
        }

        hasRendered = true
        lastRenderedItems = processedItems
        sink(Self.render(progress))
    }

    /// Clears the transient line after success or failure.
    public func finish() {
        lock.lock()
        defer { lock.unlock() }

        guard hasRendered else {
            return
        }
        sink("\r\u{001B}[2K")
        hasRendered = false
        lastRenderedItems = 0
    }

    private static func render(_ progress: ScannerProgress) -> String {
        let completion: String
        if let percentage = progress.percentage, percentage.isFinite {
            let boundedPercentage = min(100, max(0, percentage))
            completion = "\(Int(boundedPercentage.rounded()))%"
        } else {
            completion = "working"
        }
        return
            "\r\u{001B}[2KScanning \(completion) · "
            + "\(progress.processedFiles) files · "
            + "\(progress.processedFolders) folders · "
            + "\(CLIValueFormatter.bytes(progress.bytesScanned))"
    }

    private func addingWithoutOverflow(_ first: UInt64, _ second: UInt64) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}

/// A no-op progress destination used by JSON and quiet output.
public struct SilentScanProgressWriter: ScanProgressWriter, Sendable {
    /// Creates a no-op writer.
    public init() {}

    /// Ignores a progress snapshot.
    public func update(_: ScannerProgress) {}

    /// Performs no terminal cleanup.
    public func finish() {}
}
