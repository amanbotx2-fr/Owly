import Foundation

/// Discovers supported custom rule documents without parsing their contents.
public struct CustomRuleDiscovery: Sendable {
    private static let supportedExtensions: Set<String> = ["json", "yaml", "yml"]

    /// Creates a deterministic custom-rule discovery service.
    public init() {}

    /// Returns direct child rule files sorted by filename and then full path.
    ///
    /// A missing directory represents an empty custom configuration and is not an error.
    public func discover(in directory: URL) throws -> [URL] {
        guard directory.isFileURL else {
            throw CustomRuleDiscoveryError.unreadableDirectory(directory.absoluteString)
        }

        var isDirectory: ObjCBool = false
        guard
            FileManager.default.fileExists(
                atPath: directory.path,
                isDirectory: &isDirectory
            )
        else {
            return []
        }
        guard isDirectory.boolValue else {
            throw CustomRuleDiscoveryError.unreadableDirectory(directory.path)
        }

        let urls: [URL]
        do {
            urls = try FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles]
            )
        } catch {
            throw CustomRuleDiscoveryError.unreadableDirectory(directory.path)
        }

        return try urls.filter { url in
            let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
            return values.isRegularFile == true
                && values.isSymbolicLink != true
                && Self.supportedExtensions.contains(url.pathExtension.lowercased())
        }.sorted { first, second in
            let nameOrder = first.lastPathComponent.compare(
                second.lastPathComponent,
                options: [.literal],
                locale: Locale(identifier: "en_US_POSIX")
            )
            if nameOrder != .orderedSame {
                return nameOrder == .orderedAscending
            }
            return first.path < second.path
        }
    }
}

/// Strongly typed discovery failures for the custom rule directory.
public enum CustomRuleDiscoveryError: Error, Equatable, Sendable {
    /// The custom rule directory is present but cannot be enumerated.
    case unreadableDirectory(String)
}
