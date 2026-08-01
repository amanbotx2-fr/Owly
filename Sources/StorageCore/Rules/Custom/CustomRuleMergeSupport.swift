extension CustomRuleMergeState {
    mutating func resolveCustomRule(
        _ identifier: String,
        stack: [String]
    ) -> Rule? {
        if let resolved = resolvedCustomRules[identifier] {
            return resolved
        }
        guard !failedCustomIdentifiers.contains(identifier) else {
            return nil
        }
        guard let document = customDocumentsByIdentifier[identifier] else {
            return rules.first(where: { $0.id == identifier })
        }
        guard !stack.contains(identifier) else {
            recordCycle(identifier: identifier, stack: stack, document: document)
            return nil
        }

        guard let base = resolveBase(for: document, identifier: identifier, stack: stack) else {
            return nil
        }
        let rule = CustomRuleFactory().make(
            identifier: identifier,
            base: base.rule,
            document: document,
            source: policy.addedRuleSource,
            sourceIdentifier: policy.sourceIdentifier
        )
        resolvedCustomRules[identifier] = rule
        return rule
    }

    private mutating func resolveBase(
        for document: ValidatedCustomRuleDocument,
        identifier: String,
        stack: [String]
    ) -> CustomRuleBaseResolution? {
        switch document.operation {
        case .add:
            return CustomRuleBaseResolution(rule: nil)
        case .inherited(let parentIdentifier):
            guard
                let parent = resolveCustomRule(
                    parentIdentifier,
                    stack: stack + [identifier]
                )
            else {
                recordMissingParent(
                    parentIdentifier,
                    identifier: identifier,
                    document: document
                )
                return nil
            }
            return CustomRuleBaseResolution(rule: parent)
        case .override, .disable:
            return nil
        }
    }

    private mutating func recordCycle(
        identifier: String,
        stack: [String],
        document: ValidatedCustomRuleDocument
    ) {
        let cycle = (stack + [identifier]).joined(separator: " -> ")
        appendDiagnostic(
            .circularInheritance,
            document: document,
            reason: "Custom rule inheritance is circular: \(cycle).",
            field: "extends"
        )
        failedCustomIdentifiers.formUnion(stack)
        failedCustomIdentifiers.insert(identifier)
    }

    private mutating func recordMissingParent(
        _ parentIdentifier: String,
        identifier: String,
        document: ValidatedCustomRuleDocument
    ) {
        guard !failedCustomIdentifiers.contains(identifier) else {
            return
        }
        appendDiagnostic(
            .missingParent,
            document: document,
            reason: "Inheritance parent '\(parentIdentifier)' does not exist.",
            field: "extends"
        )
        failedCustomIdentifiers.insert(identifier)
    }

    mutating func registerPatterns(
        _ candidate: Rule,
        replacing existing: Rule?
    ) -> Bool {
        for pattern in candidate.pathPatterns {
            guard let owner = patternOwners[pattern] else {
                continue
            }
            if owner != existing?.id, !pendingDisabledIdentifiers.contains(owner) {
                return false
            }
        }
        if let existing {
            for pattern in existing.pathPatterns {
                patternOwners.removeValue(forKey: pattern)
            }
        }
        for pattern in candidate.pathPatterns {
            patternOwners[pattern] = candidate.id
        }
        return true
    }

    mutating func appendPatternConflict(
        for rule: Rule,
        document: ValidatedCustomRuleDocument
    ) {
        let pattern =
            rule.pathPatterns.first {
                if let owner = patternOwners[$0] {
                    return owner != rule.id
                }
                return false
            } ?? rule.pathPatterns.first ?? ""
        appendDiagnostic(
            .duplicatePattern,
            document: document,
            reason: "Path pattern '\(pattern)' is already owned by another active rule.",
            field: "pathPatterns"
        )
    }

    mutating func appendDiagnostic(
        _ code: CustomRuleDiagnosticCode,
        document: ValidatedCustomRuleDocument,
        reason: String,
        field: String
    ) {
        diagnostics.append(
            CustomRuleDiagnostic(
                code: code,
                file: document.parsed.filePath,
                ruleIdentifier: document.parsed.document.targetIdentifier,
                reason: reason,
                line: document.parsed.line(for: field)
            )
        )
    }

    mutating func rebuildIndexes() {
        indexesByIdentifier = Dictionary(
            uniqueKeysWithValues: rules.enumerated().map { ($1.id, $0) }
        )
        patternOwners = Dictionary(
            uniqueKeysWithValues: rules.flatMap { rule in
                rule.pathPatterns.map { ($0, rule.id) }
            }
        )
    }
}

private struct CustomRuleBaseResolution {
    let rule: Rule?
}
