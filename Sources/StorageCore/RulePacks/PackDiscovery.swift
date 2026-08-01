import Foundation

/// Discovers installed Rule Pack directories without parsing their contents.
public struct PackDiscovery: Sendable {
    /// Creates a deterministic pack discovery service.
    public init() {}

    /// Returns direct, non-symbolic-link pack directories in literal filename order.
    ///
    /// A missing root directory represents no installed packs and is not an error.
    public func discover(in directory: URL) throws -> [URL] {
        guard directory.isFileURL else {
            throw PackDiscoveryError.unreadableDirectory(directory.absoluteString)
        }

        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: directory.path, isDirectory: &isDirectory)
        else {
            return []
        }
        guard isDirectory.boolValue else {
            throw PackDiscoveryError.unreadableDirectory(directory.path)
        }

        let children: [URL]
        do {
            children = try FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles]
            )
        } catch {
            throw PackDiscoveryError.unreadableDirectory(directory.path)
        }

        return try children.filter { child in
            let values = try child.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            return values.isDirectory == true && values.isSymbolicLink != true
        }.sorted(by: stableURLOrder)
    }

    private func stableURLOrder(_ first: URL, _ second: URL) -> Bool {
        let nameOrder = first.lastPathComponent.compare(
            second.lastPathComponent,
            options: [.literal],
            locale: Locale(identifier: "en_US_POSIX")
        )
        return nameOrder == .orderedSame
            ? first.standardizedFileURL.path < second.standardizedFileURL.path
            : nameOrder == .orderedAscending
    }
}

/// Strongly typed failures from the installed-pack directory boundary.
public enum PackDiscoveryError: Error, Equatable, Sendable {
    /// The supplied pack root exists but cannot be enumerated as a directory.
    case unreadableDirectory(String)
}
