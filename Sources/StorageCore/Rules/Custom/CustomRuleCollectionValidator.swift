import Foundation

/// Validates custom-rule files through the same parser, validator, and merger used at startup.
///
/// Validation performs no scan, matching, runtime-registry compilation, or filesystem access
/// beyond reading the supplied rule collection and Owly's bundled rule resources.
public struct CustomRuleCollectionValidator: Sendable {
    private let loader = CustomRuleLoader()
    private let merger = CustomRuleMerger()

    /// Creates the production custom-rule collection validator.
    public init() {}

    /// Validates one file or the direct supported children of one directory.
    ///
    /// - Parameters:
    ///   - target: A `.json`, `.yaml`, or `.yml` file, or a directory containing such files.
    ///   - missingDirectoryIsEmpty: Treats an absent target as an empty collection. This is used
    ///     for Owly's optional default configuration directory.
    public func validate(
        at target: URL,
        missingDirectoryIsEmpty: Bool = false
    ) throws -> CustomRuleCollectionValidationReport {
        let target = target.standardizedFileURL
        let files = try validationFiles(
            at: target,
            missingDirectoryIsEmpty: missingDirectoryIsEmpty
        )
        if let unsupported = unsupportedDirectFile(in: files) {
            return unsupportedFileReport(target: target, file: unsupported)
        }

        let loadResult = loader.loadDocuments(files)
        let builtInRules = try RuleLoader().loadBundledRules()
        let evaluation = merger.evaluate(
            builtInRules: builtInRules,
            documents: loadResult.validDocuments,
            diagnostics: loadResult.diagnostics
        )
        return makeReport(
            target: target,
            loadResult: loadResult,
            evaluation: evaluation
        )
    }

    private func validationFiles(
        at target: URL,
        missingDirectoryIsEmpty: Bool
    ) throws -> [URL] {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: target.path, isDirectory: &isDirectory) else {
            if missingDirectoryIsEmpty {
                return []
            }
            throw CustomRuleValidationInputError.notFound(path: target.path)
        }

        if isDirectory.boolValue {
            do {
                return try CustomRuleDiscovery().discover(in: target)
            } catch {
                throw CustomRuleValidationInputError.unreadable(path: target.path)
            }
        }

        guard FileManager.default.isReadableFile(atPath: target.path) else {
            throw CustomRuleValidationInputError.unreadable(path: target.path)
        }
        return [target]
    }

    private func unsupportedDirectFile(in files: [URL]) -> URL? {
        guard files.count == 1, let file = files.first else {
            return nil
        }
        return ["json", "yaml", "yml"].contains(file.pathExtension.lowercased())
            ? nil
            : file
    }

    private func unsupportedFileReport(
        target: URL,
        file: URL
    ) -> CustomRuleCollectionValidationReport {
        let path = file.standardizedFileURL.path
        let diagnostic = CustomRuleDiagnostic(
            code: .unsupportedFile,
            file: path,
            reason: "Only .json, .yaml, and .yml custom-rule files are supported."
        )
        return CustomRuleCollectionValidationReport(
            target: target.path,
            files: [
                CustomRuleFileValidation(
                    file: file.lastPathComponent,
                    path: path,
                    ruleCount: 0,
                    isValid: false,
                    ruleIdentifier: nil,
                    schemaVersion: nil,
                    operation: nil,
                    parentIdentifier: nil,
                    inheritanceChain: [],
                    overriddenFields: []
                )
            ],
            diagnostics: [diagnostic]
        )
    }

    private func makeReport(
        target: URL,
        loadResult: CustomRuleDocumentLoadResult,
        evaluation: CustomRuleMergeEvaluation
    ) -> CustomRuleCollectionValidationReport {
        let parsedByPath = Dictionary(
            uniqueKeysWithValues: loadResult.parsedDocuments.map { ($0.filePath, $0) }
        )
        let validatedByPath = Dictionary(
            uniqueKeysWithValues: loadResult.validDocuments.map { ($0.parsed.filePath, $0) }
        )
        let errorFiles = Set(
            evaluation.diagnostics
                .filter { $0.severity == .error }
                .map(\.file)
        )
        let files = loadResult.files.map { file in
            fileValidation(
                file: file,
                parsed: parsedByPath[file.standardizedFileURL.path],
                validated: validatedByPath[file.standardizedFileURL.path],
                validatedDocuments: loadResult.validDocuments,
                hasError: errorFiles.contains(file.standardizedFileURL.path)
            )
        }
        return CustomRuleCollectionValidationReport(
            target: target.path,
            files: files,
            diagnostics: evaluation.diagnostics
        )
    }

    private func fileValidation(
        file: URL,
        parsed: ParsedCustomRuleDocument?,
        validated: ValidatedCustomRuleDocument?,
        validatedDocuments: [ValidatedCustomRuleDocument],
        hasError: Bool
    ) -> CustomRuleFileValidation {
        let document = parsed?.document
        return CustomRuleFileValidation(
            file: file.lastPathComponent,
            path: file.standardizedFileURL.path,
            ruleCount: parsed == nil ? 0 : 1,
            isValid: !hasError,
            ruleIdentifier: document?.targetIdentifier,
            schemaVersion: parsed.map {
                $0.document.schemaVersion ?? RuleSchema.currentVersion.rawValue
            },
            operation: validated?.operation.validationOperation,
            parentIdentifier: validated?.operation.parentIdentifier,
            inheritanceChain: inheritanceChain(
                for: validated,
                documents: validatedDocuments
            ),
            overriddenFields: validated?.operation.isOverride == true
                ? document?.explicitOverrideFields ?? []
                : []
        )
    }

    private func inheritanceChain(
        for document: ValidatedCustomRuleDocument?,
        documents: [ValidatedCustomRuleDocument]
    ) -> [String] {
        guard let document else {
            return []
        }
        var documentsByIdentifier: [String: ValidatedCustomRuleDocument] = [:]
        for candidate in documents {
            guard let identifier = candidate.parsed.document.id else {
                continue
            }
            if documentsByIdentifier[identifier] == nil {
                documentsByIdentifier[identifier] = candidate
            }
        }
        var chain: [String] = []
        var visited: Set<String> = []
        var current: ValidatedCustomRuleDocument? = document

        while let value = current {
            guard let identifier = value.parsed.document.targetIdentifier else {
                break
            }
            guard visited.insert(identifier).inserted else {
                chain.append(identifier)
                break
            }
            chain.append(identifier)
            guard case .inherited(let parent) = value.operation else {
                break
            }
            if let parentDocument = documentsByIdentifier[parent] {
                current = parentDocument
            } else {
                chain.append(parent)
                break
            }
        }
        return chain
    }
}

private extension CustomRuleOperation {
    var validationOperation: CustomRuleValidationOperation {
        switch self {
        case .add:
            .add
        case .inherited:
            .inherit
        case .override:
            .override
        case .disable:
            .disable
        }
    }

    var parentIdentifier: String? {
        switch self {
        case .inherited(let identifier), .override(let identifier):
            identifier
        case .add, .disable:
            nil
        }
    }

    var isOverride: Bool {
        if case .override = self {
            return true
        }
        return false
    }
}
