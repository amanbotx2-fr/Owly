import Foundation

/// Safe filesystem failures produced by explicit authoring operations.
public enum RuleAuthoringFileError: Error, Equatable, Sendable {
    case destinationExists(String)
    case invalidDestination(String)
    case writeFailed(String)
}

/// Writes author-requested templates without replacing existing files.
struct RuleAuthoringFileWriter: Sendable {
    func write(_ content: String, to target: URL) throws {
        let fileManager = FileManager.default
        let target = target.standardizedFileURL
        guard !fileManager.fileExists(atPath: target.path) else {
            throw RuleAuthoringFileError.destinationExists(target.path)
        }
        let parent = target.deletingLastPathComponent()
        do {
            try fileManager.createDirectory(
                at: parent,
                withIntermediateDirectories: true
            )
            try Data(content.utf8).write(to: target, options: .atomic)
        } catch let error as RuleAuthoringFileError {
            throw error
        } catch {
            throw RuleAuthoringFileError.writeFailed(target.path)
        }
    }

    func writePack(
        _ artifacts: [(path: String, content: String)],
        to target: URL
    ) throws {
        let fileManager = FileManager.default
        let target = target.standardizedFileURL
        guard !target.lastPathComponent.isEmpty else {
            throw RuleAuthoringFileError.invalidDestination(target.path)
        }
        guard !fileManager.fileExists(atPath: target.path) else {
            throw RuleAuthoringFileError.destinationExists(target.path)
        }

        let parent = target.deletingLastPathComponent()
        let staging = parent.appendingPathComponent(
            ".owly-\(target.lastPathComponent)-staging",
            isDirectory: true
        )
        guard !fileManager.fileExists(atPath: staging.path) else {
            throw RuleAuthoringFileError.destinationExists(staging.path)
        }

        do {
            try fileManager.createDirectory(
                at: parent,
                withIntermediateDirectories: true
            )
            try fileManager.createDirectory(at: staging, withIntermediateDirectories: false)
            for artifact in artifacts {
                let file = staging.appendingPathComponent(artifact.path)
                try fileManager.createDirectory(
                    at: file.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )
                try Data(artifact.content.utf8).write(to: file, options: .atomic)
            }
            try fileManager.moveItem(at: staging, to: target)
        } catch {
            try? fileManager.removeItem(at: staging)
            throw RuleAuthoringFileError.writeFailed(target.path)
        }
    }
}
