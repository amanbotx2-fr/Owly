import Foundation

/// Discovers, decodes, validates, and indexes declarative JSON rule files.
///
/// The loader reads rule resources only. It does not inspect the filesystem paths described by a
/// rule and performs no matching or intelligence work.
public struct RuleLoader: Sendable {
    private let validator: RuleValidator
    private let discovery: RuleDiscovery
    private let compiler: RuleCompiler

    /// Creates a rule loader with the standard validator and resource pipeline.
    public init(validator: RuleValidator = RuleValidator()) {
        self.validator = validator
        discovery = RuleDiscovery()
        compiler = RuleCompiler()
    }

    /// Creates a loader with explicit discovery, validation, and compilation components.
    public init(
        validator: RuleValidator,
        discovery: RuleDiscovery,
        compiler: RuleCompiler
    ) {
        self.validator = validator
        self.discovery = discovery
        self.compiler = compiler
    }

    /// Decodes and validates one in-memory JSON rule document.
    public func loadRule(
        from data: Data,
        source: String = "<memory>"
    ) throws -> Rule {
        let ruleFile = try decodeRuleFile(from: data, source: source)
        guard let validatedRule = try validate([ruleFile]).first else {
            throw RuleError.malformedJSON(source: source)
        }
        return validatedRule.ruleFile.rule
    }

    /// Loads, decodes, and validates one JSON rule file.
    public func loadRule(at fileURL: URL) throws -> Rule {
        let ruleFile = try readRuleFile(at: fileURL)
        guard let validatedRule = try validate([ruleFile]).first else {
            throw RuleError.malformedJSON(source: fileURL.path)
        }
        return validatedRule.ruleFile.rule
    }

    /// Loads and validates multiple JSON rule files as one rule set.
    ///
    /// The supplied URL order is preserved in the returned rules.
    public func loadRules(at fileURLs: [URL]) throws -> [Rule] {
        try loadValidatedRules(at: fileURLs).map { validated in
            validated.ruleFile.rule
        }
    }

    /// Recursively discovers and loads every `.json` rule file beneath a directory.
    ///
    /// Files are loaded in deterministic standardized full-path order. Hidden entries, symbolic
    /// links, and non-JSON resources are ignored.
    public func loadRules(in directoryURL: URL) throws -> [Rule] {
        try loadRules(at: discovery.discoverRuleFiles(in: directoryURL))
    }

    /// Loads the JSON rule files bundled in `Resources/rules`.
    public func loadBundledRules() throws -> [Rule] {
        try loadRules(in: bundledRulesURL())
    }

    /// Loads, validates, compiles, and indexes supplied rule files once.
    ///
    /// The registry retains compiled patterns and stable input order for repeated lookups and
    /// resolution.
    public func loadRegistry(at fileURLs: [URL]) throws -> RuleRegistry {
        try makeRegistry(from: loadValidatedRules(at: fileURLs))
    }

    /// Recursively discovers and loads one immutable registry.
    public func loadRegistry(in directoryURL: URL) throws -> RuleRegistry {
        try loadRegistry(at: discovery.discoverRuleFiles(in: directoryURL))
    }

    /// Loads bundled rule resources into one immutable registry.
    public func loadBundledRegistry() throws -> RuleRegistry {
        try loadRegistry(in: bundledRulesURL())
    }

    /// Collects diagnostics for every bundled rule resource without throwing.
    func bundledRulesValidationReport() -> RuleValidationReport {
        do {
            return validationReport(in: try bundledRulesURL())
        } catch let error as RuleError {
            return RuleValidationReport(
                discoveredFileCount: 0,
                decodedRuleCount: 0,
                validRuleCount: 0,
                diagnostics: [RuleDiagnostic(error: error)]
            )
        } catch {
            return RuleValidationReport(
                discoveredFileCount: 0,
                decodedRuleCount: 0,
                validRuleCount: 0,
                diagnostics: [
                    RuleDiagnostic(error: .bundledRulesUnavailable)
                ]
            )
        }
    }

    /// Collects ordered discovery, decoding, and validation diagnostics without throwing.
    public func validationReport(in directoryURL: URL) -> RuleValidationReport {
        do {
            return validationReport(
                at: try discovery.discoverRuleFiles(in: directoryURL)
            )
        } catch let error as RuleError {
            return RuleValidationReport(
                discoveredFileCount: 0,
                decodedRuleCount: 0,
                validRuleCount: 0,
                diagnostics: [
                    RuleDiagnostic(
                        error: error,
                        source: directoryURL.absoluteString
                    )
                ]
            )
        } catch {
            return RuleValidationReport(
                discoveredFileCount: 0,
                decodedRuleCount: 0,
                validRuleCount: 0,
                diagnostics: [
                    RuleDiagnostic(
                        error: .directoryReadFailed(path: directoryURL.path),
                        source: directoryURL.absoluteString
                    )
                ]
            )
        }
    }

    /// Collects ordered decoding and validation diagnostics for supplied files without throwing.
    public func validationReport(at fileURLs: [URL]) -> RuleValidationReport {
        var decodedFiles: [RuleFile] = []
        var decodedSources: [String] = []
        var diagnostics: [RuleDiagnostic] = []

        decodedFiles.reserveCapacity(fileURLs.count)
        decodedSources.reserveCapacity(fileURLs.count)

        for fileURL in fileURLs {
            do {
                decodedFiles.append(try readRuleFile(at: fileURL))
                decodedSources.append(fileURL.path)
            } catch let error as RuleError {
                diagnostics.append(
                    RuleDiagnostic(error: error, source: fileURL.absoluteString)
                )
            } catch {
                diagnostics.append(
                    RuleDiagnostic(
                        error: .malformedJSON(source: fileURL.path),
                        source: fileURL.absoluteString
                    )
                )
            }
        }

        let failures = validator.validationFailures(in: decodedFiles)
        let failedIndexes = Set(failures.map(\.ruleIndex))

        diagnostics.append(
            contentsOf: failures.map { failure in
                RuleDiagnostic(
                    reason: failure.reason,
                    source: decodedSources[failure.ruleIndex],
                    ruleIdentifier: decodedFiles[failure.ruleIndex].id
                )
            }
        )

        return RuleValidationReport(
            discoveredFileCount: fileURLs.count,
            decodedRuleCount: decodedFiles.count,
            validRuleCount: decodedFiles.count - failedIndexes.count,
            diagnostics: diagnostics
        )
    }

    private func loadValidatedRules(
        at fileURLs: [URL]
    ) throws -> [ValidatedRuleFile] {
        var ruleFiles: [RuleFile] = []
        ruleFiles.reserveCapacity(fileURLs.count)

        for fileURL in fileURLs {
            ruleFiles.append(try readRuleFile(at: fileURL))
        }
        return try validate(ruleFiles)
    }

    private func validate(_ ruleFiles: [RuleFile]) throws -> [ValidatedRuleFile] {
        do {
            return try validator.validateAndParse(ruleFiles)
        } catch let issue as RuleValidationIssue {
            throw issue.compatibilityError
        }
    }

    private func makeRegistry(
        from validatedRules: [ValidatedRuleFile]
    ) throws -> RuleRegistry {
        var compiledRules: [CompiledRule] = []
        compiledRules.reserveCapacity(validatedRules.count)

        for validatedRule in validatedRules {
            compiledRules.append(
                try compiler.compile(
                    validatedRule.ruleFile.rule,
                    parsedPatterns: validatedRule.parsedPatterns
                )
            )
        }
        return try RuleRegistry(compiledRules: compiledRules)
    }

    private func bundledRulesURL() throws -> URL {
        guard let resourceURL = Bundle.module.resourceURL else {
            throw RuleError.bundledRulesUnavailable
        }
        return resourceURL.appendingPathComponent("rules", isDirectory: true)
    }

    private func readRuleFile(at fileURL: URL) throws -> RuleFile {
        guard fileURL.isFileURL else {
            throw RuleError.unsupportedURL(fileURL.absoluteString)
        }

        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch {
            throw RuleError.fileReadFailed(path: fileURL.path)
        }
        return try decodeRuleFile(from: data, source: fileURL.path)
    }

    private func decodeRuleFile(from data: Data, source: String) throws -> RuleFile {
        do {
            return try JSONDecoder().decode(RuleFile.self, from: data)
        } catch RuleFileDecodingError.invalidEnumValue(let field, let value) {
            throw RuleError.invalidEnumValue(
                field: field,
                value: value,
                source: source
            )
        } catch DecodingError.keyNotFound(let key, _) {
            throw RuleError.missingRequiredField(
                field: key.stringValue,
                source: source
            )
        } catch DecodingError.typeMismatch(_, let context) {
            throw RuleError.invalidFieldType(
                field: context.codingPath.last?.stringValue ?? "<root>",
                source: source
            )
        } catch DecodingError.valueNotFound(_, let context) {
            throw RuleError.invalidFieldType(
                field: context.codingPath.last?.stringValue ?? "<root>",
                source: source
            )
        } catch {
            throw RuleError.malformedJSON(source: source)
        }
    }
}
