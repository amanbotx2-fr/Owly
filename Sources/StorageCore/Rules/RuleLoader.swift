import Foundation

/// Decodes and validates declarative JSON rule files.
///
/// The loader reads rule resources only. It does not inspect the filesystem paths described by a
/// rule and performs no matching or intelligence work.
public struct RuleLoader: Sendable {
    private let validator: RuleValidator

    /// Creates a rule loader with the standard validator.
    public init(validator: RuleValidator = RuleValidator()) {
        self.validator = validator
    }

    /// Decodes and validates one in-memory JSON rule document.
    public func loadRule(
        from data: Data,
        source: String = "<memory>"
    ) throws -> Rule {
        let ruleFile = try decodeRuleFile(from: data, source: source)
        try validator.validate(ruleFile)
        return ruleFile.rule
    }

    /// Loads, decodes, and validates one JSON rule file.
    public func loadRule(at fileURL: URL) throws -> Rule {
        let ruleFile = try readRuleFile(at: fileURL)
        try validator.validate(ruleFile)
        return ruleFile.rule
    }

    /// Loads and validates multiple JSON rule files as one rule set.
    ///
    /// The supplied URL order is preserved in the returned rules.
    public func loadRules(at fileURLs: [URL]) throws -> [Rule] {
        let ruleFiles = try fileURLs.map(readRuleFile(at:))
        try validator.validate(ruleFiles)
        return ruleFiles.map(\.rule)
    }

    /// Loads every `.json` rule file directly contained in a directory.
    ///
    /// Files are loaded in deterministic full-path order. Non-JSON resources are ignored.
    public func loadRules(in directoryURL: URL) throws -> [Rule] {
        guard directoryURL.isFileURL else {
            throw RuleError.unsupportedURL(directoryURL.absoluteString)
        }

        let fileURLs: [URL]
        do {
            fileURLs = try FileManager.default.contentsOfDirectory(
                at: directoryURL,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            )
        } catch {
            throw RuleError.directoryReadFailed(path: directoryURL.path)
        }

        let ruleURLs = fileURLs.filter {
            $0.pathExtension.lowercased() == "json"
        }.sorted {
            $0.path < $1.path
        }
        return try loadRules(at: ruleURLs)
    }

    /// Loads the JSON rule files bundled in `Resources/rules`.
    public func loadBundledRules() throws -> [Rule] {
        guard let resourceURL = Bundle.module.resourceURL else {
            throw RuleError.bundledRulesUnavailable
        }

        let rulesURL = resourceURL.appendingPathComponent("rules", isDirectory: true)
        return try loadRules(in: rulesURL)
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
