import Foundation

/// A thread-safe cooperative cancellation token for filesystem scans.
public final class ScannerCancellation: @unchecked Sendable {
    private let lock = NSLock()
    private var cancellationRequested = false

    /// Creates an active cancellation token.
    public init() {}

    /// Whether cancellation has been requested.
    public var isCancelled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return cancellationRequested
    }

    /// Requests cancellation of the scan using this token.
    public func cancel() {
        lock.lock()
        cancellationRequested = true
        lock.unlock()
    }
}
