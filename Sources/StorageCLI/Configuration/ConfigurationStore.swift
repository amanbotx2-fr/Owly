import AppKit
import Foundation

/// Stable failures produced while managing the persistent configuration file.
public enum ConfigurationStoreError: Error, Equatable, Sendable {
    /// The configuration file could not be read.
    case readFailed(String)

    /// The configuration file could not be written atomically.
    case writeFailed(String)

    /// The configuration file could not be removed.
    case resetFailed(String)
}

protocol ConfigurationStore: Sendable {
    func write(_ document: ConfigurationDocument, to url: URL) throws
    func reset(at url: URL) throws
}

/// Atomically persists canonical YAML and performs explicit resets.
struct NativeConfigurationStore: ConfigurationStore {
    func write(_ document: ConfigurationDocument, to url: URL) throws {
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try Data(ConfigurationSerializer().serialize(document).utf8).write(
                to: url,
                options: .atomic
            )
        } catch {
            throw ConfigurationStoreError.writeFailed(url.path)
        }
    }

    func reset(at url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return
        }
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            throw ConfigurationStoreError.resetFailed(url.path)
        }
    }
}

protocol ConfigurationEditor: Sendable {
    func open(_ url: URL) async -> Bool
}

struct NativeConfigurationEditor: ConfigurationEditor {
    func open(_ url: URL) async -> Bool {
        await MainActor.run {
            NSWorkspace.shared.open(url)
        }
    }
}
