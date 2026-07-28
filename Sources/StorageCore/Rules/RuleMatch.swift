/// An immutable record of one successful rule-pattern comparison with one tree node.
///
/// The node and rule identifiers keep the result independent of object ownership. The complete
/// typed match result is retained so later matcher versions can add metadata without changing the
/// resolver's output shape.
public struct RuleMatch: Equatable, Hashable, Sendable {
    /// The stable identifier of the matched tree node.
    public let nodeIdentifier: String

    /// The candidate path that satisfied the pattern.
    public let matchedPath: String

    /// The stable identifier of the matching rule.
    public let ruleIdentifier: String

    /// The zero-based position of the matched pattern in the original rule.
    public let patternIndex: Int

    /// The compiled path pattern that matched the candidate.
    public let matchedPattern: PathPattern

    /// The typed result returned by the path matcher.
    public let matchResult: MatchResult

    /// Creates an immutable rule-match record.
    public init(
        nodeIdentifier: String,
        matchedPath: String,
        ruleIdentifier: String,
        patternIndex: Int,
        matchedPattern: PathPattern,
        matchResult: MatchResult
    ) {
        self.nodeIdentifier = nodeIdentifier
        self.matchedPath = matchedPath
        self.ruleIdentifier = ruleIdentifier
        self.patternIndex = patternIndex
        self.matchedPattern = matchedPattern
        self.matchResult = matchResult
    }
}
