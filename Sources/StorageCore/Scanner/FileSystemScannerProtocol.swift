import Foundation

/// A thread-safe callback that receives scan progress snapshots.
public typealias ScannerProgressHandler = @Sendable (ScannerProgress) -> Void

/// The filesystem discovery contract shared by Owly interfaces.
public protocol FileSystemScannerProtocol: Sendable {
    /// Discovers the filesystem hierarchy rooted at a URL.
    ///
    /// - Parameters:
    ///   - rootURL: The file or directory URL to scan.
    ///   - configuration: Options controlling traversal.
    ///   - cancellation: A cooperative cancellation token.
    ///   - progress: An optional callback for point-in-time scan progress.
    /// - Returns: An immutable result containing the discovered hierarchy and storage totals.
    func scan(
        at rootURL: URL,
        configuration: ScannerConfiguration,
        cancellation: ScannerCancellation,
        progress: ScannerProgressHandler?
    ) async throws -> ScanResult
}
