import Foundation

/// Strongly typed consistency failures produced while finalizing rule matches.
public enum RuleConflictResolverError: Error, Equatable, Sendable {
    /// More than one compiled rule uses the same stable identifier.
    case duplicateCompiledRuleIdentifier(String)

    /// A match references a rule that was not supplied to the conflict resolver.
    case missingCompiledRule(ruleIdentifier: String)

    /// A match does not reference the compiled pattern at its declared index.
    case invalidPatternReference(ruleIdentifier: String, patternIndex: Int)

    /// A supplied match carries a nonmatching result.
    case nonMatchingInput(ruleIdentifier: String, patternIndex: Int)

    /// Matches with one node identifier disagree about the node's path.
    case inconsistentNodePath(
        nodeIdentifier: String,
        expectedPath: String,
        actualPath: String
    )
}

extension RuleConflictResolverError: LocalizedError {
    /// A human-readable explanation of the conflict-resolution failure.
    public var errorDescription: String? {
        switch self {
        case .duplicateCompiledRuleIdentifier(let identifier):
            "More than one compiled rule uses identifier '\(identifier)'."
        case .missingCompiledRule(let ruleIdentifier):
            "No compiled rule was supplied for match rule '\(ruleIdentifier)'."
        case .invalidPatternReference(let ruleIdentifier, let patternIndex):
            "Rule '\(ruleIdentifier)' has no matching compiled pattern at index \(patternIndex)."
        case .nonMatchingInput(let ruleIdentifier, let patternIndex):
            "Rule '\(ruleIdentifier)' pattern \(patternIndex) did not produce a successful match."
        case .inconsistentNodePath(let nodeIdentifier, let expectedPath, let actualPath):
            "Node '\(nodeIdentifier)' has conflicting paths '\(expectedPath)' and '\(actualPath)'."
        }
    }
}

/// Reduces complete rule-match output to one authoritative resolution per matched node.
///
/// Nodes retain first-appearance order from the supplied matches. Every candidate is validated
/// against the supplied compiled rules, ranked deterministically, and preserved as either the
/// originating match or an internally available discarded match.
public struct RuleConflictResolver: Sendable {
    private let precedence: RulePrecedence
    private let confidenceEngine: RuleConfidenceEngine
    private let riskEngine: RuleRiskEngine

    /// Creates an immutable conflict resolver from deterministic rule policies.
    public init(
        precedence: RulePrecedence = RulePrecedence(),
        confidenceEngine: RuleConfidenceEngine = RuleConfidenceEngine(),
        riskEngine: RuleRiskEngine = RuleRiskEngine()
    ) {
        self.precedence = precedence
        self.confidenceEngine = confidenceEngine
        self.riskEngine = riskEngine
    }

    /// Produces one final resolution for each node represented by the supplied matches.
    ///
    /// - Throws: ``RuleConflictResolverError`` when matches and compiled rules are inconsistent.
    public func resolve(
        matches: [RuleMatch],
        rules: [CompiledRule]
    ) throws -> [RuleResolution] {
        guard !matches.isEmpty else {
            return []
        }

        let rulesByIdentifier = try makeRuleLookup(from: rules)
        var groups: [MatchGroup] = []
        var groupIndexByNodeIdentifier: [String: Int] = [:]

        for match in matches {
            let candidate = try makeCandidate(
                from: match,
                rulesByIdentifier: rulesByIdentifier
            )

            if let groupIndex = groupIndexByNodeIdentifier[match.nodeIdentifier] {
                guard groups[groupIndex].matchedPath == match.matchedPath else {
                    throw RuleConflictResolverError.inconsistentNodePath(
                        nodeIdentifier: match.nodeIdentifier,
                        expectedPath: groups[groupIndex].matchedPath,
                        actualPath: match.matchedPath
                    )
                }
                groups[groupIndex].candidates.append(candidate)
            } else {
                groupIndexByNodeIdentifier[match.nodeIdentifier] = groups.count
                groups.append(
                    MatchGroup(
                        matchedPath: match.matchedPath,
                        candidates: [candidate]
                    )
                )
            }
        }

        return groups.map(makeResolution(from:))
    }

    private func makeRuleLookup(
        from rules: [CompiledRule]
    ) throws -> [String: RuleEntry] {
        var rulesByIdentifier: [String: RuleEntry] = [:]
        rulesByIdentifier.reserveCapacity(rules.count)

        for (order, rule) in rules.enumerated() {
            guard rulesByIdentifier[rule.id] == nil else {
                throw RuleConflictResolverError.duplicateCompiledRuleIdentifier(rule.id)
            }
            rulesByIdentifier[rule.id] = RuleEntry(rule: rule, order: order)
        }

        return rulesByIdentifier
    }

    private func makeCandidate(
        from match: RuleMatch,
        rulesByIdentifier: [String: RuleEntry]
    ) throws -> Candidate {
        guard match.matchResult.isMatch else {
            throw RuleConflictResolverError.nonMatchingInput(
                ruleIdentifier: match.ruleIdentifier,
                patternIndex: match.patternIndex
            )
        }
        guard let ruleEntry = rulesByIdentifier[match.ruleIdentifier] else {
            throw RuleConflictResolverError.missingCompiledRule(
                ruleIdentifier: match.ruleIdentifier
            )
        }
        guard
            ruleEntry.rule.patterns.indices.contains(match.patternIndex),
            ruleEntry.rule.patterns[match.patternIndex].index == match.patternIndex,
            ruleEntry.rule.patterns[match.patternIndex].pattern == match.matchedPattern
        else {
            throw RuleConflictResolverError.invalidPatternReference(
                ruleIdentifier: match.ruleIdentifier,
                patternIndex: match.patternIndex
            )
        }

        return Candidate(
            match: match,
            rule: ruleEntry.rule,
            ruleOrder: ruleEntry.order
        )
    }

    private func makeResolution(from group: MatchGroup) -> RuleResolution {
        var selectedIndex = group.candidates.startIndex

        for candidateIndex in group.candidates.indices.dropFirst() {
            let candidate = group.candidates[candidateIndex]
            let selected = group.candidates[selectedIndex]

            if precedence.prefers(
                candidate.match,
                ruleOrder: candidate.ruleOrder,
                over: selected.match,
                ruleOrder: selected.ruleOrder
            ) {
                selectedIndex = candidateIndex
            }
        }

        let selected = group.candidates[selectedIndex]
        let discardedMatches = group.candidates.indices.compactMap { index in
            index == selectedIndex ? nil : group.candidates[index].match
        }

        return RuleResolution(
            originatingMatch: selected.match,
            compiledRule: selected.rule,
            confidence: confidenceEngine.confidence(for: selected.rule),
            riskLevel: riskEngine.riskLevel(for: selected.rule),
            safeToDelete: riskEngine.safeToDelete(for: selected.rule),
            discardedMatches: discardedMatches
        )
    }
}

private struct RuleEntry {
    let rule: CompiledRule
    let order: Int
}

private struct Candidate {
    let match: RuleMatch
    let rule: CompiledRule
    let ruleOrder: Int
}

private struct MatchGroup {
    let matchedPath: String
    var candidates: [Candidate]
}
