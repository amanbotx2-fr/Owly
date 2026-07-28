/// An immutable rule whose declarative path strings have been parsed for repeated matching.
///
/// A compiled rule preserves its original rule and the original order of its path patterns.
/// Create instances with ``RuleCompiler`` so raw pattern strings are never matched directly.
public struct CompiledRule: Equatable, Hashable, Identifiable, Sendable {
    /// A parsed path pattern paired with its zero-based position in the original rule.
    public struct IndexedPattern: Equatable, Hashable, Sendable {
        /// The zero-based position of the pattern in ``Rule/pathPatterns``.
        public let index: Int

        /// The parsed path pattern ready for lexical matching.
        public let pattern: PathPattern
    }

    /// The validated domain rule from which this representation was compiled.
    public let rule: Rule

    /// Parsed patterns in the same order as the original rule's path-pattern strings.
    public let patterns: [IndexedPattern]

    /// The stable identifier inherited from the original rule.
    public var id: String {
        rule.id
    }

    init(rule: Rule, patterns: [IndexedPattern]) {
        self.rule = rule
        self.patterns = patterns
    }
}
