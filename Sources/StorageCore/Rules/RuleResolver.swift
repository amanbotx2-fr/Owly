/// Resolves compiled rules against an immutable tree.
///
/// Resolution is deterministic and read-only. Nodes use the tree's pre-order depth-first
/// traversal, followed by the supplied rule order and each rule's original pattern order. Every
/// successful comparison is emitted; no precedence, ranking, or deduplication is applied.
public struct RuleResolver: Sendable {
    private let matcher: PathMatcher

    /// Creates an immutable resolver with a lexical path matcher.
    public init(matcher: PathMatcher = PathMatcher()) {
        self.matcher = matcher
    }

    /// Returns every successful match between the tree and the supplied compiled rules.
    ///
    /// An empty tree, an empty rules collection, or a compiled rule without patterns produces no
    /// matches for the corresponding input.
    public func resolve(
        tree: Tree,
        rules: [CompiledRule]
    ) -> [RuleMatch] {
        resolve(
            tree: tree,
            rules: rules,
            additionalCandidatePath: { _ in nil }
        )
    }

    func resolve(
        tree: Tree,
        rules: [CompiledRule],
        additionalCandidatePath: @Sendable (String) -> String?
    ) -> [RuleMatch] {
        guard !tree.isEmpty, !rules.isEmpty else {
            return []
        }

        var matches: [RuleMatch] = []

        for node in tree.traversal.depthFirst() {
            let additionalPath = additionalCandidatePath(node.path)

            for rule in rules {
                for indexedPattern in rule.patterns {
                    var result = matcher.match(
                        indexedPattern.pattern,
                        against: node.path
                    )
                    if !result.isMatch, let additionalPath {
                        result = matcher.match(
                            indexedPattern.pattern,
                            against: additionalPath
                        )
                    }
                    guard result.isMatch else {
                        continue
                    }

                    matches.append(
                        RuleMatch(
                            nodeIdentifier: node.id,
                            matchedPath: node.path,
                            ruleIdentifier: rule.id,
                            patternIndex: indexedPattern.index,
                            matchedPattern: indexedPattern.pattern,
                            matchResult: result
                        )
                    )
                }
            }
        }

        return matches
    }
}
