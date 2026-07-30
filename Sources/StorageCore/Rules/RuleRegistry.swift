/// A stable zero-based position in one immutable ``RuleRegistry``.
public struct RuleRegistryIndex: RawRepresentable, Codable, Comparable, Hashable, Sendable {
    /// The zero-based rule position.
    public let rawValue: Int

    /// Creates a typed registry position.
    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    /// Orders indexes by their deterministic registry position.
    public static func < (lhs: RuleRegistryIndex, rhs: RuleRegistryIndex) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// An immutable, indexed collection of validated and compiled rules.
///
/// Registry order is the supplied order, which is deterministic when created by ``RuleLoader``.
/// Identifiers, applications, authors, categories, and raw path-pattern strings are indexed once
/// during initialization. Compiled patterns are retained so callers never need to reparse them.
public struct RuleRegistry: Sendable {
    /// Domain rules in stable registry order.
    public let rules: [Rule]

    /// Compiled rules in the same stable order as ``rules``.
    public let compiledRules: [CompiledRule]

    /// Complete metadata in the same stable order as ``rules``.
    public let metadata: [RuleMetadata]

    private let indexByIdentifier: [String: RuleRegistryIndex]
    private let indexesByApplication: [String: [RuleRegistryIndex]]
    private let indexesByAuthor: [String: [RuleRegistryIndex]]
    private let indexesByCategory: [RuleCategory: [RuleRegistryIndex]]
    private let indexesByPathPattern: [String: [RuleRegistryIndex]]

    /// Creates and compiles a registry from domain rules.
    ///
    /// The rules are compiled once. Duplicate identifiers are rejected before indexes are
    /// published.
    public init(rules: [Rule]) throws {
        try self.init(compiledRules: RuleCompiler().compile(rules))
    }

    /// Creates a registry from reusable compiled rules.
    public init(compiledRules: [CompiledRule]) throws {
        var rules: [Rule] = []
        var metadata: [RuleMetadata] = []
        var indexByIdentifier: [String: RuleRegistryIndex] = [:]
        var indexesByApplication: [String: [RuleRegistryIndex]] = [:]
        var indexesByAuthor: [String: [RuleRegistryIndex]] = [:]
        var indexesByCategory: [RuleCategory: [RuleRegistryIndex]] = [:]
        var indexesByPathPattern: [String: [RuleRegistryIndex]] = [:]
        var pathPatternOwners: [String: String] = [:]

        rules.reserveCapacity(compiledRules.count)
        metadata.reserveCapacity(compiledRules.count)
        indexByIdentifier.reserveCapacity(compiledRules.count)

        for (position, compiledRule) in compiledRules.enumerated() {
            let index = RuleRegistryIndex(rawValue: position)
            let rule = compiledRule.rule

            guard indexByIdentifier.updateValue(index, forKey: rule.id) == nil else {
                throw RuleError.duplicateRuleID(rule.id)
            }

            rules.append(rule)
            metadata.append(rule.metadata)
            indexesByApplication[rule.application, default: []].append(index)
            indexesByAuthor[rule.author, default: []].append(index)
            indexesByCategory[rule.category, default: []].append(index)

            for pattern in rule.pathPatterns {
                guard pathPatternOwners.updateValue(rule.id, forKey: pattern) == nil else {
                    throw RuleError.duplicatePathPattern(
                        pattern: pattern,
                        ruleID: rule.id
                    )
                }
                indexesByPathPattern[pattern, default: []].append(index)
            }
        }

        self.rules = rules
        self.compiledRules = compiledRules
        self.metadata = metadata
        self.indexByIdentifier = indexByIdentifier
        self.indexesByApplication = indexesByApplication
        self.indexesByAuthor = indexesByAuthor
        self.indexesByCategory = indexesByCategory
        self.indexesByPathPattern = indexesByPathPattern
    }

    /// The number of registered rules.
    public var count: Int {
        rules.count
    }

    /// Whether the registry contains no rules.
    public var isEmpty: Bool {
        rules.isEmpty
    }

    /// Returns the stable index for an identifier.
    public func index(forIdentifier identifier: String) -> RuleRegistryIndex? {
        indexByIdentifier[identifier]
    }

    /// Returns a rule by stable identifier.
    public func rule(forIdentifier identifier: String) -> Rule? {
        guard let index = index(forIdentifier: identifier) else {
            return nil
        }
        return rule(at: index)
    }

    /// Returns a compiled rule by stable identifier.
    public func compiledRule(forIdentifier identifier: String) -> CompiledRule? {
        guard let index = index(forIdentifier: identifier) else {
            return nil
        }
        return compiledRule(at: index)
    }

    /// Returns complete metadata by stable identifier.
    public func metadata(forIdentifier identifier: String) -> RuleMetadata? {
        guard let index = index(forIdentifier: identifier) else {
            return nil
        }
        return metadata(at: index)
    }

    /// Returns the rule at a stable index, or `nil` for an index from another registry.
    public func rule(at index: RuleRegistryIndex) -> Rule? {
        guard rules.indices.contains(index.rawValue) else {
            return nil
        }
        return rules[index.rawValue]
    }

    /// Returns the compiled rule at a stable index.
    public func compiledRule(at index: RuleRegistryIndex) -> CompiledRule? {
        guard compiledRules.indices.contains(index.rawValue) else {
            return nil
        }
        return compiledRules[index.rawValue]
    }

    /// Returns metadata at a stable index.
    public func metadata(at index: RuleRegistryIndex) -> RuleMetadata? {
        guard metadata.indices.contains(index.rawValue) else {
            return nil
        }
        return metadata[index.rawValue]
    }

    /// Returns stable indexes for an exact application name.
    public func indexes(forApplication application: String) -> [RuleRegistryIndex] {
        indexesByApplication[application] ?? []
    }

    /// Returns stable indexes for an exact author name.
    public func indexes(forAuthor author: String) -> [RuleRegistryIndex] {
        indexesByAuthor[author] ?? []
    }

    /// Returns stable indexes for a category.
    public func indexes(forCategory category: RuleCategory) -> [RuleRegistryIndex] {
        indexesByCategory[category] ?? []
    }

    /// Returns stable indexes for an exact raw path-pattern string.
    public func indexes(forPathPattern pattern: String) -> [RuleRegistryIndex] {
        indexesByPathPattern[pattern] ?? []
    }

    /// Resolves stable indexes to rules while preserving index order.
    public func rules(at indexes: [RuleRegistryIndex]) -> [Rule] {
        indexes.compactMap(rule(at:))
    }
}
