import Foundation

/// Finds conventionally named fixture files in deterministic order.
struct RuleFixtureDiscovery: Sendable {
    private static let fixtureSuffix = ".fixtures.json"

    func discover(for target: URL) -> RuleFixtureDiscoveryResult {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: target.path, isDirectory: &isDirectory) else {
            return RuleFixtureDiscoveryResult(files: [], diagnostics: [])
        }

        let location = fixtureLocation(
            for: target,
            targetIsDirectory: isDirectory.boolValue
        )
        var fixtureDirectoryFlag: ObjCBool = false
        guard
            FileManager.default.fileExists(
                atPath: location.directory.path,
                isDirectory: &fixtureDirectoryFlag
            )
        else {
            return RuleFixtureDiscoveryResult(files: [], diagnostics: [])
        }
        guard fixtureDirectoryFlag.boolValue else {
            return failure("The fixture path exists but is not a directory.")
        }

        do {
            let children = try FileManager.default.contentsOfDirectory(
                at: location.directory,
                includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles]
            )
            let files = try children.filter { child in
                try isFixtureFile(child, selectedFilename: location.selectedFilename)
            }.sorted(by: stableURLOrder)
            return RuleFixtureDiscoveryResult(files: files, diagnostics: [])
        } catch {
            return failure("The fixture directory could not be read.")
        }
    }

    private func fixtureLocation(
        for target: URL,
        targetIsDirectory: Bool
    ) -> RuleFixtureLocation {
        if targetIsDirectory {
            return RuleFixtureLocation(
                directory: target.appendingPathComponent("fixtures", isDirectory: true),
                selectedFilename: nil
            )
        }
        return RuleFixtureLocation(
            directory:
                target
                .deletingLastPathComponent()
                .appendingPathComponent("fixtures", isDirectory: true),
            selectedFilename: target.deletingPathExtension().lastPathComponent
                + Self.fixtureSuffix
        )
    }

    private func isFixtureFile(
        _ child: URL,
        selectedFilename: String?
    ) throws -> Bool {
        guard child.lastPathComponent.hasSuffix(Self.fixtureSuffix) else {
            return false
        }
        if let selectedFilename, child.lastPathComponent != selectedFilename {
            return false
        }
        let values = try child.resourceValues(
            forKeys: [.isRegularFileKey, .isSymbolicLinkKey]
        )
        return values.isRegularFile == true && values.isSymbolicLink != true
    }

    private func failure(_ message: String) -> RuleFixtureDiscoveryResult {
        RuleFixtureDiscoveryResult(
            files: [],
            diagnostics: [
                RuleFixtureDiagnostic(
                    file: "fixtures",
                    fixtureIndex: nil,
                    fixtureName: nil,
                    path: nil,
                    code: .fixtureDirectoryUnreadable,
                    message: message,
                    expected: nil,
                    actual: nil
                )
            ]
        )
    }

    private func stableURLOrder(_ first: URL, _ second: URL) -> Bool {
        let comparison = first.lastPathComponent.compare(
            second.lastPathComponent,
            options: [.literal],
            locale: Locale(identifier: "en_US_POSIX")
        )
        return comparison == .orderedSame
            ? first.standardizedFileURL.path < second.standardizedFileURL.path
            : comparison == .orderedAscending
    }
}

private struct RuleFixtureLocation {
    let directory: URL
    let selectedFilename: String?
}

struct RuleFixtureDiscoveryResult {
    let files: [URL]
    let diagnostics: [RuleFixtureDiagnostic]
}
