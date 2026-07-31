import Foundation

/// Loads, validates, and merges user-defined rules into an immutable runtime registry.
///
/// Custom files are parsed once during initialization. Invalid documents produce diagnostics and
/// do not prevent independent valid documents from becoming active.
public struct CustomRuleLoader: Sendable {
    private let discovery = CustomRuleDiscovery()
    private let parser = CustomRuleParser()
    private let validator = CustomRuleValidator()
    private let merger = CustomRuleMerger()

    /// Creates a custom-rule loader using native file APIs.
    public init() {}

    /// Returns the conventional custom rule directory beneath a user's home directory.
    public static func defaultDirectory(homeDirectory: URL) -> URL {
        homeDirectory
            .appendingPathComponent(".config", isDirectory: true)
            .appendingPathComponent("owly", isDirectory: true)
            .appendingPathComponent("rules", isDirectory: true)
    }

    /// Loads custom documents and merges every valid operation over the supplied built-in rules.
    ///
    /// Discovery, file, parse, and validation failures are returned in the runtime report. They
    /// never discard the valid built-in registry or terminate loading of later files.
    public func load(
        builtInRegistry: RuleRegistry,
        from directory: URL
    ) -> RuleRuntime {
        let directoryPath = directory.standardizedFileURL.path
        let files: [URL]
        do {
            files = try discovery.discover(in: directory)
        } catch {
            return discoveryFailure(
                builtInRegistry: builtInRegistry,
                directoryPath: directoryPath
            )
        }

        let loadResult = loadDocuments(files)
        return merger.merge(
            builtInRegistry: builtInRegistry,
            documents: loadResult.documents,
            initialDiagnostics: loadResult.diagnostics,
            directory: directoryPath
        )
    }

    private func loadDocuments(
        _ files: [URL]
    ) -> (documents: [ValidatedCustomRuleDocument], diagnostics: [CustomRuleDiagnostic]) {
        var validDocuments: [ValidatedCustomRuleDocument] = []
        var diagnostics: [CustomRuleDiagnostic] = []
        validDocuments.reserveCapacity(files.count)

        for file in files {
            switch loadDocument(file) {
            case .success(let document):
                validDocuments.append(document)
            case .failure(let diagnostic):
                diagnostics.append(diagnostic)
            }
        }
        return (validDocuments, diagnostics)
    }

    private func loadDocument(
        _ file: URL
    ) -> Result<ValidatedCustomRuleDocument, CustomRuleDiagnostic> {
        do {
            return validator.validate(try parser.parse(fileURL: file))
        } catch let error as CustomRuleParsingError {
            return .failure(
                CustomRuleDiagnostic(
                    code: error.code,
                    file: file.standardizedFileURL.path,
                    reason: error.reason,
                    line: error.line
                )
            )
        } catch {
            return .failure(
                CustomRuleDiagnostic(
                    code: .malformedDocument,
                    file: file.standardizedFileURL.path,
                    reason: "The custom rule document could not be parsed."
                )
            )
        }
    }

    private func discoveryFailure(
        builtInRegistry: RuleRegistry,
        directoryPath: String
    ) -> RuleRuntime {
        RuleRuntime(
            registry: builtInRegistry,
            report: RuleRuntimeReport(
                builtInRuleCount: builtInRegistry.count,
                customRuleCount: 0,
                overrideCount: 0,
                disabledCount: 0,
                loadedFiles: [],
                diagnostics: [
                    CustomRuleDiagnostic(
                        code: .directoryReadFailed,
                        file: directoryPath,
                        reason: "The custom rule directory could not be read."
                    )
                ],
                customRuleDirectory: directoryPath
            )
        )
    }
}
