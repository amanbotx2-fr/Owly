struct CustomRuleMerger: Sendable {
    func merge(
        builtInRegistry: RuleRegistry,
        documents: [ValidatedCustomRuleDocument],
        initialDiagnostics: [CustomRuleDiagnostic],
        directory: String
    ) -> RuleRuntime {
        var evaluation = evaluate(
            builtInRules: builtInRegistry.rules,
            documents: documents,
            diagnostics: initialDiagnostics
        )
        return evaluation.runtime(
            fallbackRegistry: builtInRegistry,
            documents: documents,
            directory: directory
        )
    }

    func evaluate(
        builtInRules: [Rule],
        documents: [ValidatedCustomRuleDocument],
        diagnostics: [CustomRuleDiagnostic],
        policy: CustomRuleMergePolicy = .custom
    ) -> CustomRuleMergeEvaluation {
        var state = CustomRuleMergeState(
            builtInRules: builtInRules,
            documents: documents,
            diagnostics: diagnostics,
            policy: policy
        )
        state.prepareOperations()
        state.applyOverrides()
        state.applyCustomRules()
        state.applyDisables()
        return state.evaluation()
    }
}

struct CustomRuleMergePolicy {
    let addedRuleSource: RuleSource
    let overrideRuleSource: RuleSource
    let sourceIdentifier: String?

    static let custom = CustomRuleMergePolicy(
        addedRuleSource: .custom,
        overrideRuleSource: .customOverride,
        sourceIdentifier: nil
    )

    static func rulePack(identifier: String) -> CustomRuleMergePolicy {
        CustomRuleMergePolicy(
            addedRuleSource: .rulePack,
            overrideRuleSource: .rulePack,
            sourceIdentifier: identifier
        )
    }
}

struct CustomRuleMergeState {
    let builtInRules: [Rule]
    let builtInIdentifiers: Set<String>
    let documents: [ValidatedCustomRuleDocument]
    let policy: CustomRuleMergePolicy
    var diagnostics: [CustomRuleDiagnostic]

    var rules: [Rule]
    var indexesByIdentifier: [String: Int]
    var patternOwners: [String: String]
    var acceptedOverrides: [ValidatedCustomRuleDocument] = []
    var acceptedCustomRules: [ValidatedCustomRuleDocument] = []
    var acceptedDisables: [ValidatedCustomRuleDocument] = []
    var customDocumentsByIdentifier: [String: ValidatedCustomRuleDocument] = [:]
    var resolvedCustomRules: [String: Rule] = [:]
    var failedCustomIdentifiers: Set<String> = []
    var pendingDisabledIdentifiers: Set<String> = []
    var successfulFiles: Set<String> = []
    var overrideCount = 0
    var customRuleCount = 0
    var disabledCount = 0

    init(
        builtInRules: [Rule],
        documents: [ValidatedCustomRuleDocument],
        diagnostics: [CustomRuleDiagnostic],
        policy: CustomRuleMergePolicy
    ) {
        self.builtInRules = builtInRules
        builtInIdentifiers = Set(builtInRules.map(\.id))
        self.documents = documents
        self.policy = policy
        self.diagnostics = diagnostics
        rules = builtInRules
        indexesByIdentifier = Dictionary(
            uniqueKeysWithValues: builtInRules.enumerated().map { ($1.id, $0) }
        )
        patternOwners = Dictionary(
            uniqueKeysWithValues: builtInRules.flatMap { rule in
                rule.pathPatterns.map { ($0, rule.id) }
            }
        )
    }

    mutating func prepareOperations() {
        var customIdentifiers: Set<String> = []
        var overrideIdentifiers: Set<String> = []
        var disableIdentifiers: Set<String> = []

        for document in documents {
            switch document.operation {
            case .add, .inherited:
                prepareCustomRule(document, identifiers: &customIdentifiers)
            case .override(let identifier):
                prepareOverride(
                    document,
                    identifier: identifier,
                    identifiers: &overrideIdentifiers
                )
            case .disable(let identifier):
                prepareDisable(
                    document,
                    identifier: identifier,
                    identifiers: &disableIdentifiers
                )
            }
        }
    }

    private mutating func prepareCustomRule(
        _ document: ValidatedCustomRuleDocument,
        identifiers: inout Set<String>
    ) {
        guard let identifier = document.parsed.document.id else {
            return
        }
        guard indexesByIdentifier[identifier] == nil else {
            appendDiagnostic(
                .duplicateIdentifier,
                document: document,
                reason: "Rule '\(identifier)' duplicates an existing registry identifier.",
                field: "id"
            )
            return
        }
        guard identifiers.insert(identifier).inserted else {
            appendDiagnostic(
                .duplicateIdentifier,
                document: document,
                reason: "Custom rule identifier '\(identifier)' is duplicated.",
                field: "id"
            )
            return
        }
        acceptedCustomRules.append(document)
        customDocumentsByIdentifier[identifier] = document
    }

    private mutating func prepareOverride(
        _ document: ValidatedCustomRuleDocument,
        identifier: String,
        identifiers: inout Set<String>
    ) {
        guard identifiers.insert(identifier).inserted else {
            appendDiagnostic(
                .duplicateOverride,
                document: document,
                reason: "Rule '\(identifier)' is overridden more than once.",
                field: "extends"
            )
            return
        }
        acceptedOverrides.append(document)
    }

    private mutating func prepareDisable(
        _ document: ValidatedCustomRuleDocument,
        identifier: String,
        identifiers: inout Set<String>
    ) {
        guard identifiers.insert(identifier).inserted else {
            appendDiagnostic(
                .duplicateIdentifier,
                document: document,
                reason: "Rule '\(identifier)' is disabled more than once.",
                field: "disable"
            )
            return
        }
        acceptedDisables.append(document)
        pendingDisabledIdentifiers.insert(identifier)
    }

    mutating func applyOverrides() {
        for document in acceptedOverrides {
            guard case .override(let identifier) = document.operation else {
                continue
            }
            guard
                let index = indexesByIdentifier[identifier],
                builtInIdentifiers.contains(identifier)
            else {
                appendDiagnostic(
                    .missingParent,
                    document: document,
                    reason: "Override parent '\(identifier)' does not exist.",
                    field: "extends"
                )
                continue
            }

            let candidate = CustomRuleFactory().make(
                identifier: identifier,
                base: rules[index],
                document: document,
                source: policy.overrideRuleSource,
                sourceIdentifier: policy.sourceIdentifier
            )
            guard registerPatterns(candidate, replacing: rules[index]) else {
                appendPatternConflict(for: candidate, document: document)
                continue
            }
            rules[index] = candidate
            overrideCount += 1
            successfulFiles.insert(document.parsed.filePath)
        }
    }

    mutating func applyCustomRules() {
        for document in acceptedCustomRules {
            guard
                let identifier = document.parsed.document.id,
                let candidate = resolveCustomRule(identifier, stack: [])
            else {
                continue
            }
            guard registerPatterns(candidate, replacing: nil) else {
                appendPatternConflict(for: candidate, document: document)
                failedCustomIdentifiers.insert(candidate.id)
                continue
            }
            indexesByIdentifier[candidate.id] = rules.count
            rules.append(candidate)
            customRuleCount += 1
            successfulFiles.insert(document.parsed.filePath)
        }
    }

    mutating func applyDisables() {
        var disabledIdentifiers: Set<String> = []

        for document in acceptedDisables {
            guard case .disable(let identifier) = document.operation else {
                continue
            }
            guard builtInIdentifiers.contains(identifier) else {
                appendDiagnostic(
                    .missingParent,
                    document: document,
                    reason:
                        "Registry rule '\(identifier)' cannot be disabled because it does not exist.",
                    field: "disable"
                )
                continue
            }
            disabledIdentifiers.insert(identifier)
            disabledCount += 1
            successfulFiles.insert(document.parsed.filePath)
        }

        guard !disabledIdentifiers.isEmpty else {
            return
        }
        rules.removeAll { disabledIdentifiers.contains($0.id) }
        rebuildIndexes()
    }

    func evaluation() -> CustomRuleMergeEvaluation {
        CustomRuleMergeEvaluation(
            rules: rules,
            diagnostics: diagnostics,
            successfulFiles: successfulFiles,
            customRuleCount: customRuleCount,
            overrideCount: overrideCount,
            disabledCount: disabledCount
        )
    }
}

struct CustomRuleMergeEvaluation {
    let rules: [Rule]
    var diagnostics: [CustomRuleDiagnostic]
    var successfulFiles: Set<String>
    var customRuleCount: Int
    var overrideCount: Int
    var disabledCount: Int

    mutating func runtime(
        fallbackRegistry: RuleRegistry,
        documents: [ValidatedCustomRuleDocument],
        directory: String
    ) -> RuleRuntime {
        let registry: RuleRegistry
        do {
            registry = try RuleRegistry(rules: rules)
        } catch {
            diagnostics.append(
                CustomRuleDiagnostic(
                    code: .invalidOperation,
                    file: directory,
                    reason:
                        "The merged custom registry was inconsistent; built-in rules remain active."
                )
            )
            registry = fallbackRegistry
            customRuleCount = 0
            overrideCount = 0
            disabledCount = 0
            successfulFiles.removeAll()
        }

        let loadedFiles = documents.compactMap { document -> String? in
            guard successfulFiles.contains(document.parsed.filePath) else {
                return nil
            }
            return document.parsed.fileURL.lastPathComponent
        }
        return RuleRuntime(
            registry: registry,
            report: RuleRuntimeReport(
                builtInRuleCount: fallbackRegistry.count,
                customRuleCount: customRuleCount,
                overrideCount: overrideCount,
                disabledCount: disabledCount,
                loadedFiles: loadedFiles,
                diagnostics: diagnostics,
                customRuleDirectory: directory
            )
        )
    }

    mutating func runtime(
        fallbackRules: [Rule],
        builtInRuleCount: Int,
        packReport: PackRuntimeReport,
        documents: [ValidatedCustomRuleDocument],
        directory: String
    ) throws -> RuleRuntime {
        let registry: RuleRegistry
        do {
            registry = try RuleRegistry(rules: rules)
        } catch {
            diagnostics.append(
                CustomRuleDiagnostic(
                    code: .invalidOperation,
                    file: directory,
                    reason:
                        "The merged custom registry was inconsistent; bundled and pack rules remain active."
                )
            )
            registry = try RuleRegistry(rules: fallbackRules)
            customRuleCount = 0
            overrideCount = 0
            disabledCount = 0
            successfulFiles.removeAll()
        }

        let loadedFiles = documents.compactMap { document -> String? in
            guard successfulFiles.contains(document.parsed.filePath) else {
                return nil
            }
            return document.parsed.fileURL.lastPathComponent
        }
        return RuleRuntime(
            registry: registry,
            report: RuleRuntimeReport(
                builtInRuleCount: builtInRuleCount,
                customRuleCount: customRuleCount,
                overrideCount: overrideCount,
                disabledCount: disabledCount,
                loadedFiles: loadedFiles,
                diagnostics: diagnostics,
                customRuleDirectory: directory,
                packReport: packReport
            )
        )
    }

}
