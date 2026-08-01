import Foundation

@testable import StorageCore

final class PackTestDirectory {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("OwlyRulePacks-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    @discardableResult
    func createPack(
        directory: String,
        id: String,
        name: String? = nil,
        version: String = "1.0.0",
        minimumOwlyVersion: String = "1.0.0",
        extraManifestField: String? = nil,
        rules: [(String, String)] = []
    ) throws -> URL {
        let pack = url.appendingPathComponent(directory, isDirectory: true)
        let ruleDirectory = pack.appendingPathComponent("rules", isDirectory: true)
        try FileManager.default.createDirectory(
            at: ruleDirectory, withIntermediateDirectories: true)
        let extra = extraManifestField.map { ",\n  \($0)" } ?? ""
        try write(
            """
            {
              "schemaVersion": 1,
              "id": "\(id)",
              "name": "\(name ?? id)",
              "version": "\(version)",
              "description": "Deterministic test knowledge.",
              "author": "Owly Tests",
              "license": "MIT",
              "homepage": "https://example.com/\(id)",
              "minimumOwlyVersion": "\(minimumOwlyVersion)"\(extra)
            }
            """,
            to: pack.appendingPathComponent("manifest.json")
        )
        for (filename, contents) in rules {
            try write(contents, to: ruleDirectory.appendingPathComponent(filename))
        }
        return pack
    }

    func write(_ value: String, to file: URL) throws {
        try Data(value.utf8).write(to: file)
    }
}

func packRule(
    id: String,
    path: String,
    application: String = "Pack Tool"
) -> String {
    """
    id: \(id)
    match:
      path: \(path)
    recommendation: safe
    application: \(application)
    reason: Pack-managed reproducible cache.
    """
}
