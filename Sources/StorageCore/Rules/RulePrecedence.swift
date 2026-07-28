/// Applies deterministic precedence to successful compiled-pattern matches.
///
/// Version one ranks greater path-component depth first, then greater logical path length, exact
/// patterns, earlier rule order, and earlier pattern order. A directory prefix's trailing slash is
/// a kind marker and is not counted toward logical path length.
public struct RulePrecedence: Sendable {
    /// Creates a stateless precedence policy.
    public init() {}

    /// Returns whether a candidate should replace the current selected match.
    public func prefers(
        _ candidate: RuleMatch,
        ruleOrder candidateRuleOrder: Int,
        over selected: RuleMatch,
        ruleOrder selectedRuleOrder: Int
    ) -> Bool {
        let candidateRank = rank(for: candidate, ruleOrder: candidateRuleOrder)
        let selectedRank = rank(for: selected, ruleOrder: selectedRuleOrder)

        if candidateRank.componentCount != selectedRank.componentCount {
            return candidateRank.componentCount > selectedRank.componentCount
        }
        if candidateRank.pathLength != selectedRank.pathLength {
            return candidateRank.pathLength > selectedRank.pathLength
        }
        if candidateRank.isExact != selectedRank.isExact {
            return candidateRank.isExact
        }
        if candidateRank.ruleOrder != selectedRank.ruleOrder {
            return candidateRank.ruleOrder < selectedRank.ruleOrder
        }
        if candidateRank.patternOrder != selectedRank.patternOrder {
            return candidateRank.patternOrder < selectedRank.patternOrder
        }
        return false
    }

    private func rank(
        for match: RuleMatch,
        ruleOrder: Int
    ) -> Rank {
        let path = logicalPath(of: match.matchedPattern)
        var componentCount = 0

        for component in path.split(separator: "/", omittingEmptySubsequences: true)
        where component != "~" {
            componentCount += 1
        }

        return Rank(
            componentCount: componentCount,
            pathLength: path.utf8.count,
            isExact: match.matchedPattern.kind == .exact,
            ruleOrder: ruleOrder,
            patternOrder: match.patternIndex
        )
    }

    private func logicalPath(of pattern: PathPattern) -> Substring {
        if pattern.kind == .directoryPrefix, pattern.original.hasSuffix("/") {
            return pattern.original.dropLast()
        }
        return pattern.original[...]
    }

    private struct Rank {
        let componentCount: Int
        let pathLength: Int
        let isExact: Bool
        let ruleOrder: Int
        let patternOrder: Int
    }
}
