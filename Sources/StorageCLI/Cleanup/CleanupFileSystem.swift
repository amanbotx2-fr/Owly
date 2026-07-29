import Foundation

/// The minimal filesystem boundary used only after explicit cleanup authorization.
protocol CleanupFileSystem: Sendable {
    /// Returns whether a filesystem entry currently exists at the supplied path.
    func itemExists(atPath path: String) async -> Bool

    /// Removes one filesystem entry.
    func removeItem(atPath path: String) async throws
}

/// Typed failures hidden behind the cleanup filesystem boundary.
enum CleanupFileSystemError: Error, Equatable, Sendable {
    case removalFailed
}

/// The production cleanup adapter backed by native Foundation APIs.
struct NativeCleanupFileSystem: CleanupFileSystem, Sendable {
    func itemExists(atPath path: String) async -> Bool {
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: path) {
            return true
        }
        return (try? fileManager.destinationOfSymbolicLink(atPath: path)) != nil
    }

    func removeItem(atPath path: String) async throws {
        do {
            try FileManager.default.removeItem(atPath: path)
        } catch {
            throw CleanupFileSystemError.removalFailed
        }
    }
}
