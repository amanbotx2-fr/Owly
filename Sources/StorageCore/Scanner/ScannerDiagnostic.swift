/// Native filesystem APIs associated with scanner permission diagnostics.
public enum ScannerFileSystemAPI: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// `FileManager.attributesOfItem(atPath:)`.
    case attributesOfItem = "FileManager.attributesOfItem(atPath:)"

    /// `FileManager.contentsOfDirectory(at:includingPropertiesForKeys:options:)`.
    case contentsOfDirectory =
        "FileManager.contentsOfDirectory(at:includingPropertiesForKeys:options:)"

    /// `FileManager.attributesOfFileSystem(forPath:)`.
    case attributesOfFileSystem = "FileManager.attributesOfFileSystem(forPath:)"

    /// A typed dependency failed without exposing a native filesystem API.
    case unknown = "Unknown filesystem API"
}

/// Immutable native diagnostics for one filesystem item skipped during scanning.
public struct ScannerDiagnostic: Codable, Equatable, Hashable, Sendable {
    /// The path that could not be inspected.
    public let path: String

    /// The native API that reported the failure.
    public let api: ScannerFileSystemAPI

    /// A deterministic user-facing reason derived from the native error code.
    public let reason: String

    /// The Cocoa error code in the underlying error chain, when present.
    public let cocoaErrorCode: Int?

    /// The POSIX error code in the underlying error chain, when present.
    public let posixErrorCode: Int?

    /// Creates an immutable scanner diagnostic.
    public init(
        path: String,
        api: ScannerFileSystemAPI,
        reason: String,
        cocoaErrorCode: Int?,
        posixErrorCode: Int?
    ) {
        self.path = path
        self.api = api
        self.reason = reason
        self.cocoaErrorCode = cocoaErrorCode
        self.posixErrorCode = posixErrorCode
    }
}
