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
            documents: loadResult.validDocuments,
            initialDiagnostics: loadResult.diagnostics,
            directory: directoryPath
        )
    }

    /// Merges user documents over built-in and installed-pack rules, then compiles one registry.
    func load(
        baseRules: [Rule],
        builtInRuleCount: Int,
        packReport: PackRuntimeReport,
        from directory: URL
    ) throws -> RuleRuntime {
        let directoryPath = directory.standardizedFileURL.path
        let files: [URL]
        var initialDiagnostics: [CustomRuleDiagnostic] = []
        do {
            files = try discovery.discover(in: directory)
        } catch {
            files = []
            initialDiagnostics.append(
                CustomRuleDiagnostic(
                    code: .directoryReadFailed,
                    file: directoryPath,
                    reason: "The custom rule directory could not be read."
                )
            )
        }

        let loadResult = loadDocuments(files)
        var evaluation = merger.evaluate(
            builtInRules: baseRules,
            documents: loadResult.validDocuments,
            diagnostics: initialDiagnostics + loadResult.diagnostics
        )
        return try evaluation.runtime(
            fallbackRules: baseRules,
            builtInRuleCount: builtInRuleCount,
            packReport: packReport,
            documents: loadResult.validDocuments,
            directory: directoryPath
        )
    }

    func loadDocuments(
        _ files: [URL]
    ) -> CustomRuleDocumentLoadResult {
        var parsedDocuments: [ParsedCustomRuleDocument] = []
        var validDocuments: [ValidatedCustomRuleDocument] = []
        var diagnostics: [CustomRuleDiagnostic] = []
        parsedDocuments.reserveCapacity(files.count)
        validDocuments.reserveCapacity(files.count)

        for file in files {
            do {
                let parsed = try parser.parse(fileURL: file)
                parsedDocuments.append(parsed)
                switch validator.validate(parsed) {
                case .success(let document):
                    validDocuments.append(document)
                case .failure(let diagnostic):
                    diagnostics.append(diagnostic)
                }
            } catch let error as CustomRuleParsingError {
                diagnostics.append(
                    CustomRuleDiagnostic(
                        code: error.code,
                        file: file.standardizedFileURL.path,
                        reason: error.reason,
                        line: error.line
                    )
                )
            } catch {
                diagnostics.append(
                    CustomRuleDiagnostic(
                        code: .malformedDocument,
                        file: file.standardizedFileURL.path,
                        reason: "The custom rule document could not be parsed."
                    )
                )
            }
        }
        return CustomRuleDocumentLoadResult(
            files: files,
            parsedDocuments: parsedDocuments,
            validDocuments: validDocuments,
            diagnostics: diagnostics
        )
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

struct CustomRuleDocumentLoadResult {
    let files: [URL]
    let parsedDocuments: [ParsedCustomRuleDocument]
    let validDocuments: [ValidatedCustomRuleDocument]
    let diagnostics: [CustomRuleDiagnostic]
}
