import Foundation

enum ConfigurationFileReadResult: Sendable {
    case missing
    case contents(Data)
    case unreadable
}

protocol ConfigurationFileReader: Sendable {
    func read(at url: URL) -> ConfigurationFileReadResult
}

struct NativeConfigurationFileReader: ConfigurationFileReader {
    func read(at url: URL) -> ConfigurationFileReadResult {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return .missing
        }
        guard let data = try? Data(contentsOf: url) else {
            return .unreadable
        }
        return .contents(data)
    }
}

/// Loads, parses, validates, and resolves configuration exactly once.
struct ConfigurationLoader: Sendable {
    let reader: any ConfigurationFileReader

    init(reader: any ConfigurationFileReader = NativeConfigurationFileReader()) {
        self.reader = reader
    }

    func load(
        from url: URL,
        environment: [String: String] = [:]
    ) -> ConfigurationState {
        let loaded = parse(reader.read(at: url))
        return state(
            document: loaded.document,
            url: url,
            exists: loaded.exists,
            environment: environment,
            diagnostics: loaded.diagnostics
        )
    }

    static func defaultURL(homeDirectory: URL) -> URL {
        homeDirectory
            .appendingPathComponent(".config", isDirectory: true)
            .appendingPathComponent("owly", isDirectory: true)
            .appendingPathComponent("config.yaml", isDirectory: false)
    }
}

private extension ConfigurationLoader {
    func parse(_ fileResult: ConfigurationFileReadResult) -> ConfigurationLoadedFile {
        switch fileResult {
        case .missing:
            return ConfigurationLoadedFile(exists: false)
        case .unreadable:
            return ConfigurationLoadedFile(
                exists: true,
                diagnostics: [
                    ConfigurationDiagnostic(
                        severity: .error,
                        code: .unreadableFile,
                        key: nil,
                        line: nil,
                        message: "The configuration file could not be read."
                    )
                ]
            )
        case .contents(let data):
            return parse(data)
        }
    }

    func parse(_ data: Data) -> ConfigurationLoadedFile {
        guard let source = String(data: data, encoding: .utf8) else {
            return ConfigurationLoadedFile(
                exists: true,
                diagnostics: [
                    ConfigurationDiagnostic(
                        severity: .error,
                        code: .malformedYAML,
                        key: nil,
                        line: nil,
                        message: "The configuration file is not valid UTF-8."
                    )
                ]
            )
        }
        do {
            return ConfigurationLoadedFile(
                document: try ConfigurationYAMLParser().parse(source),
                exists: true
            )
        } catch let error as ConfigurationYAMLParsingError {
            return ConfigurationLoadedFile(
                exists: true,
                diagnostics: [
                    ConfigurationDiagnostic(
                        severity: .error,
                        code: error.isDuplicate ? .duplicateKey : .malformedYAML,
                        key: nil,
                        line: error.line,
                        message: error.reason
                    )
                ]
            )
        } catch {
            return ConfigurationLoadedFile(
                exists: true,
                diagnostics: [
                    ConfigurationDiagnostic(
                        severity: .error,
                        code: .malformedYAML,
                        key: nil,
                        line: nil,
                        message: "The configuration YAML could not be parsed."
                    )
                ]
            )
        }
    }

    func state(
        document: ConfigurationDocument,
        url: URL,
        exists: Bool,
        environment: [String: String],
        diagnostics initialDiagnostics: [ConfigurationDiagnostic]
    ) -> ConfigurationState {
        let fileValidation = ConfigurationValidator().validate(document)
        let environmentResolution = ConfigurationEnvironment().resolve(
            document,
            environment: environment
        )
        let resolvedValidation = ConfigurationValidator().validate(environmentResolution.document)
        let diagnostics = ConfigurationDiagnostic.ordered(
            initialDiagnostics + fileValidation.diagnostics + environmentResolution.diagnostics
        )
        return ConfigurationState(
            configuration: resolvedValidation.configuration,
            document: document,
            fileURL: url.standardizedFileURL,
            fileExists: exists,
            diagnostics: diagnostics,
            loadedFileCount: exists ? 1 : 0
        )
    }
}

private struct ConfigurationLoadedFile {
    let document: ConfigurationDocument
    let exists: Bool
    let diagnostics: [ConfigurationDiagnostic]

    init(
        document: ConfigurationDocument = ConfigurationDocument(),
        exists: Bool,
        diagnostics: [ConfigurationDiagnostic] = []
    ) {
        self.document = document
        self.exists = exists
        self.diagnostics = diagnostics
    }
}
