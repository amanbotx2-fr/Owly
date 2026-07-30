import Foundation

/// Discovers declarative rule files without decoding or interpreting their contents.
///
/// Discovery is recursive, skips hidden entries and symbolic links, and returns regular `.json`
/// files in deterministic standardized-path order.
public struct RuleDiscovery: Sendable {
    /// Creates a stateless rule-resource discoverer.
    public init() {}

    /// Returns every rule file beneath a directory in deterministic order.
    public func discoverRuleFiles(in directoryURL: URL) throws -> [URL] {
        guard directoryURL.isFileURL else {
            throw RuleError.unsupportedURL(directoryURL.absoluteString)
        }

        var pendingDirectories = [directoryURL.standardizedFileURL]
        var ruleFiles: [URL] = []

        while let directory = pendingDirectories.popLast() {
            let children: [URL]
            do {
                children = try FileManager.default.contentsOfDirectory(
                    at: directory,
                    includingPropertiesForKeys: [
                        .isDirectoryKey,
                        .isRegularFileKey,
                        .isSymbolicLinkKey,
                    ],
                    options: [.skipsHiddenFiles]
                )
            } catch {
                throw RuleError.directoryReadFailed(path: directory.path)
            }

            for child in children {
                let values: URLResourceValues
                do {
                    values = try child.resourceValues(
                        forKeys: [
                            .isDirectoryKey,
                            .isRegularFileKey,
                            .isSymbolicLinkKey,
                        ]
                    )
                } catch {
                    throw RuleError.directoryReadFailed(path: child.path)
                }

                guard values.isSymbolicLink != true else {
                    continue
                }
                let isRuleFile =
                    values.isRegularFile == true
                    && child.pathExtension.lowercased() == "json"

                if values.isDirectory == true {
                    pendingDirectories.append(child.standardizedFileURL)
                } else if isRuleFile {
                    ruleFiles.append(child.standardizedFileURL)
                }
            }
        }

        return ruleFiles.sorted { first, second in
            first.path < second.path
        }
    }
}
