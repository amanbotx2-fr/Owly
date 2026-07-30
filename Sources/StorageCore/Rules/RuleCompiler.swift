/// Converts validated rules into immutable representations ready for repeated resolution.
///
/// Compilation performs no filesystem access and preserves rule and pattern order. Validation of
/// rule metadata remains the responsibility of ``RuleValidator``.
public struct RuleCompiler: Sendable {
    private let parser: PathPatternParser

    /// Creates a stateless compiler using the version-one path-pattern parser.
    public init() {
        parser = PathPatternParser()
    }

    /// Compiles one validated rule.
    ///
    /// - Throws: ``RuleResolverError`` when a rule violates the compiled representation's
    ///   invariants.
    public func compile(_ rule: Rule) throws -> CompiledRule {
        guard !rule.pathPatterns.isEmpty else {
            throw RuleResolverError.missingPathPatterns(ruleID: rule.id)
        }

        var patterns: [CompiledRule.IndexedPattern] = []
        patterns.reserveCapacity(rule.pathPatterns.count)

        for (index, source) in rule.pathPatterns.enumerated() {
            do {
                patterns.append(
                    CompiledRule.IndexedPattern(
                        index: index,
                        pattern: try parser.parse(source)
                    )
                )
            } catch let error as PathPatternError {
                throw RuleResolverError.invalidPathPattern(
                    ruleID: rule.id,
                    patternIndex: index,
                    pattern: source,
                    reason: error
                )
            }
        }

        return CompiledRule(rule: rule, patterns: patterns)
    }

    /// Compiles validated rules while preserving their supplied order.
    ///
    /// The operation is atomic: an error prevents a partial compiled collection from being
    /// returned.
    public func compile(_ rules: [Rule]) throws -> [CompiledRule] {
        try rules.map(compile)
    }

    func compile(
        _ rule: Rule,
        parsedPatterns: [PathPattern]
    ) throws -> CompiledRule {
        guard !rule.pathPatterns.isEmpty else {
            throw RuleResolverError.missingPathPatterns(ruleID: rule.id)
        }
        guard parsedPatterns.count == rule.pathPatterns.count else {
            throw RuleResolverError.missingPathPatterns(ruleID: rule.id)
        }

        var indexedPatterns: [CompiledRule.IndexedPattern] = []
        indexedPatterns.reserveCapacity(parsedPatterns.count)

        for (index, pattern) in parsedPatterns.enumerated() {
            guard pattern.original == rule.pathPatterns[index] else {
                throw RuleResolverError.invalidPathPattern(
                    ruleID: rule.id,
                    patternIndex: index,
                    pattern: rule.pathPatterns[index],
                    reason: .malformedPrefix(pattern: rule.pathPatterns[index])
                )
            }
            indexedPatterns.append(
                CompiledRule.IndexedPattern(
                    index: index,
                    pattern: pattern
                )
            )
        }

        return CompiledRule(rule: rule, patterns: indexedPatterns)
    }
}
