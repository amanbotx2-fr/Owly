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

/// A thread-safe, rate-limited terminal progress display.
public final class TerminalScanProgressWriter: ScanProgressWriter, @unchecked Sendable {
    private static let progressBarWidth = 24
    private static let renderedLineCount = 5

    private let lock = NSLock()
    private let sink: @Sendable (String) -> Void
    private let currentTime: @Sendable () -> TimeInterval
    private let isEnabled: Bool
    private let minimumItemDelta: UInt64
    private let minimumUpdateInterval: TimeInterval
    private var hasRendered = false
    private var lastRenderedItems: UInt64 = 0
    private var lastRenderedAt: TimeInterval?
    private var startedAt: TimeInterval?

    /// Creates a terminal progress writer that writes to standard error.
    public convenience init() {
        self.init(
            isEnabled: isatty(STDERR_FILENO) != 0,
            minimumItemDelta: 100,
            minimumUpdateInterval: 0.1,
            currentTime: { ProcessInfo.processInfo.systemUptime },
            sink: { text in
                try? FileHandle.standardError.write(contentsOf: Data(text.utf8))
            }
        )
    }

    /// Creates a terminal progress writer with an injectable text sink.
    public init(
        minimumItemDelta: UInt64 = 1,
        minimumUpdateInterval: TimeInterval = 0,
        currentTime: @escaping @Sendable () -> TimeInterval = {
            ProcessInfo.processInfo.systemUptime
        },
        sink: @escaping @Sendable (String) -> Void
    ) {
        self.isEnabled = true
        self.minimumItemDelta = max(1, minimumItemDelta)
        self.minimumUpdateInterval = max(0, minimumUpdateInterval)
        self.currentTime = currentTime
        self.sink = sink
    }

    private init(
        isEnabled: Bool,
        minimumItemDelta: UInt64,
        minimumUpdateInterval: TimeInterval,
        currentTime: @escaping @Sendable () -> TimeInterval,
        sink: @escaping @Sendable (String) -> Void
    ) {
        self.isEnabled = isEnabled
        self.minimumItemDelta = minimumItemDelta
        self.minimumUpdateInterval = minimumUpdateInterval
        self.currentTime = currentTime
        self.sink = sink
    }

    /// Renders deterministic, coalesced progress from monotonic scanner counters.
    public func update(_ progress: ScannerProgress) {
        lock.lock()
        defer { lock.unlock() }

        guard isEnabled else {
            return
        }

        let now = currentTime()
        if startedAt == nil {
            startedAt = now
        }

        let processedItems = addingWithoutOverflow(
            progress.processedFiles,
            progress.processedFolders
        )
        let itemThresholdReached =
            processedItems
            >= addingWithoutOverflow(
                lastRenderedItems,
                minimumItemDelta
            )
        let intervalReached =
            lastRenderedAt.map {
                now - $0 >= minimumUpdateInterval
            } ?? true
        let isComplete =
            progress.percentage.map {
                $0.isFinite && $0 >= 100
            } ?? false
        let shouldRender =
            !hasRendered
            || isComplete
            || itemThresholdReached && intervalReached
        guard shouldRender else {
            return
        }

        let prefix = hasRendered ? Self.clearRenderedBlock() : ""
        hasRendered = true
        lastRenderedItems = processedItems
        lastRenderedAt = now
        sink(
            prefix
                + Self.render(
                    progress,
                    elapsed: max(0, now - (startedAt ?? now))
                )
        )
    }

    /// Clears the complete transient block after success or failure.
    public func finish() {
        lock.lock()
        defer { lock.unlock() }

        guard hasRendered else {
            return
        }
        sink(Self.clearRenderedBlock())
        hasRendered = false
        lastRenderedItems = 0
        lastRenderedAt = nil
        startedAt = nil
    }

    private static func render(
        _ progress: ScannerProgress,
        elapsed: TimeInterval
    ) -> String {
        let completion: String
        let completedBlocks: Int
        if let percentage = progress.percentage, percentage.isFinite {
            let boundedPercentage = min(100, max(0, percentage))
            completion = "\(Int(boundedPercentage.rounded()))%"
            completedBlocks = Int(
                (boundedPercentage / 100 * Double(progressBarWidth)).rounded(.down)
            )
        } else {
            completion = "working"
            completedBlocks = 0
        }
        let remainingBlocks = max(0, progressBarWidth - completedBlocks)
        let progressBar =
            String(repeating: "█", count: completedBlocks)
            + String(repeating: "░", count: remainingBlocks)

        return [
            "Scanning... [\(progressBar)] \(completion)",
            "Folders : \(CLIValueFormatter.count(progress.processedFolders))",
            "Files   : \(CLIValueFormatter.count(progress.processedFiles))",
            "Size    : \(CLIValueFormatter.bytes(progress.bytesScanned))",
            "Elapsed : \(CLIValueFormatter.shortDuration(elapsed))",
        ].joined(separator: "\n")
    }

    private static func clearRenderedBlock() -> String {
        var output = "\r\u{001B}[2K"
        for _ in 1..<renderedLineCount {
            output += "\u{001B}[1A\r\u{001B}[2K"
        }
        return output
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
