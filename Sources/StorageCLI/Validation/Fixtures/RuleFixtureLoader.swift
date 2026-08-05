import Foundation

/// Discovers and decodes rule fixture files without reading candidate paths.
struct RuleFixtureLoader: Sendable {
    private let discovery = RuleFixtureDiscovery()
    private let validator = RuleFixtureValidator()

    func load(for target: URL) -> RuleFixtureLoadResult {
        let discovered = discovery.discover(for: target.standardizedFileURL)
        guard discovered.diagnostics.isEmpty else {
            return RuleFixtureLoadResult(
                files: [],
                fixtures: [],
                diagnostics: discovered.diagnostics
            )
        }

        var fixtures: [IndexedRuleFixture] = []
        var diagnostics: [RuleFixtureDiagnostic] = []
        for file in discovered.files {
            let loaded = load(file)
            fixtures.append(contentsOf: loaded.fixtures)
            diagnostics.append(contentsOf: loaded.diagnostics)
        }
        return RuleFixtureLoadResult(
            files: discovered.files.map { "fixtures/\($0.lastPathComponent)" },
            fixtures: fixtures,
            diagnostics: diagnostics
        )
    }

    private func load(_ file: URL) -> RuleFixtureLoadResult {
        let relativeFile = "fixtures/\(file.lastPathComponent)"
        do {
            let data = try Data(contentsOf: file)
            let header = try JSONDecoder().decode(RuleFixtureDocumentHeader.self, from: data)
            guard RuleFixtureSchema.supportedVersions.contains(header.schemaVersion) else {
                return unsupportedVersion(header.schemaVersion, file: relativeFile)
            }
            let document = try JSONDecoder().decode(RuleFixtureDocument.self, from: data)
            return load(document, file: relativeFile)
        } catch let error as DecodingError {
            return failedFile(
                relativeFile,
                code: .malformedFixtureDocument,
                message: decodingMessage(error)
            )
        } catch {
            return failedFile(
                relativeFile,
                code: .fixtureFileUnreadable,
                message: "The fixture file could not be read."
            )
        }
    }

    private func load(
        _ document: RuleFixtureDocument,
        file: String
    ) -> RuleFixtureLoadResult {
        guard RuleFixtureSchema.supportedVersions.contains(document.schemaVersion) else {
            return failedFile(
                file,
                code: .unsupportedSchemaVersion,
                message: "Fixture schema version \(document.schemaVersion) is not supported."
            )
        }

        let fixtures = document.fixtures.enumerated().map { index, fixture in
            IndexedRuleFixture(file: file, index: index, fixture: fixture)
        }
        return RuleFixtureLoadResult(
            files: [file],
            fixtures: fixtures,
            diagnostics: fixtures.flatMap(validator.validate)
        )
    }

    private func failedFile(
        _ file: String,
        code: RuleFixtureDiagnosticCode,
        message: String
    ) -> RuleFixtureLoadResult {
        RuleFixtureLoadResult(
            files: [file],
            fixtures: [],
            diagnostics: [
                RuleFixtureDiagnostic(
                    file: file,
                    fixtureIndex: nil,
                    fixtureName: nil,
                    path: nil,
                    code: code,
                    message: message,
                    expected: nil,
                    actual: nil
                )
            ]
        )
    }

    private func unsupportedVersion(
        _ version: Int,
        file: String
    ) -> RuleFixtureLoadResult {
        failedFile(
            file,
            code: .unsupportedSchemaVersion,
            message: "Fixture schema version \(version) is not supported."
        )
    }

    private func decodingMessage(_ error: DecodingError) -> String {
        switch error {
        case .keyNotFound(let key, let context):
            return
                "Fixture field '\(key.stringValue)' is required at \(codingPath(context.codingPath))."
        case .typeMismatch(_, let context), .valueNotFound(_, let context):
            return "Fixture value has the wrong type at \(codingPath(context.codingPath))."
        case .dataCorrupted(let context):
            return "Fixture value is invalid at \(codingPath(context.codingPath))."
        @unknown default:
            return "The fixture document is malformed."
        }
    }

    private func codingPath(_ codingPath: [any CodingKey]) -> String {
        let value = codingPath.map { key in
            key.intValue.map { "[\($0)]" } ?? key.stringValue
        }.joined(separator: ".")
        return value.isEmpty ? "<root>" : value.replacingOccurrences(of: ".[", with: "[")
    }
}
