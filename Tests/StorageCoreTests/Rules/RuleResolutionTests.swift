import XCTest

@testable import StorageCore

final class RuleResolutionTests: XCTestCase {
    private let compiler = RuleCompiler()
    private let conflictResolver = RuleConflictResolver()
    private let matchResolver = RuleResolver()
    private let precedence = RulePrecedence()

    func testSingleMatchProducesCompleteImmutableResolution() throws {
        let rule = try compileRule(
            id: "alpha-rule",
            category: .developerTool,
            riskLevel: .review,
            confidence: 0.73,
            safeToDelete: false,
            patterns: ["/root/alpha"]
        )
        let matches = matchResolver.resolve(
            tree: Tree(root: TreeFixtures.sampleRoot()),
            rules: [rule]
        )

        let resolutions = try conflictResolver.resolve(
            matches: matches,
            rules: [rule]
        )
        let resolution = try XCTUnwrap(resolutions.first)

        XCTAssertEqual(resolutions.count, 1)
        XCTAssertEqual(resolution.id, "/root/alpha")
        XCTAssertEqual(resolution.nodeIdentifier, "/root/alpha")
        XCTAssertEqual(resolution.matchedPath, "/root/alpha")
        XCTAssertEqual(resolution.resolvedRuleIdentifier, "alpha-rule")
        XCTAssertEqual(resolution.originatingPattern.original, "/root/alpha")
        XCTAssertEqual(resolution.category, .developerTool)
        XCTAssertEqual(resolution.riskLevel, .review)
        XCTAssertEqual(resolution.confidence, 0.73)
        XCTAssertFalse(resolution.safeToDelete)
        XCTAssertEqual(resolution.ruleMetadata, rule.rule)
        XCTAssertEqual(resolution.originatingMatch, matches[0])
        XCTAssertEqual(resolution.discardedMatches, [])
    }

    func testExactPatternWinsOverBroaderPrefix() throws {
        let prefixRule = try compileRule(
            id: "prefix-rule",
            patterns: ["/root/alpha/"]
        )
        let exactRule = try compileRule(
            id: "exact-rule",
            patterns: ["/root/alpha/deep/leaf.bin"]
        )
        let rules = [prefixRule, exactRule]
        let matches = matchResolver.resolve(
            tree: Tree(root: TreeFixtures.sampleRoot()),
            rules: rules
        )

        let resolutions = try conflictResolver.resolve(
            matches: matches,
            rules: rules
        )
        let leaf = try XCTUnwrap(
            resolutions.first {
                $0.matchedPath == "/root/alpha/deep/leaf.bin"
            }
        )

        XCTAssertEqual(leaf.resolvedRuleIdentifier, "exact-rule")
        XCTAssertEqual(leaf.originatingPattern.kind, .exact)
        XCTAssertEqual(
            leaf.discardedMatches.map(\.ruleIdentifier),
            ["prefix-rule"]
        )
    }

    func testLongerMoreSpecificPrefixWinsOverBroadPrefix() throws {
        let broadRule = try compileRule(
            id: "broad-rule",
            patterns: ["/root/"]
        )
        let narrowRule = try compileRule(
            id: "narrow-rule",
            patterns: ["/root/alpha/deep/"]
        )
        let rules = [broadRule, narrowRule]
        let matches = matchResolver.resolve(
            tree: Tree(root: TreeFixtures.sampleRoot()),
            rules: rules
        )

        let resolutions = try conflictResolver.resolve(
            matches: matches,
            rules: rules
        )
        let leaf = try XCTUnwrap(
            resolutions.first {
                $0.matchedPath == "/root/alpha/deep/leaf.bin"
            }
        )

        XCTAssertEqual(leaf.resolvedRuleIdentifier, "narrow-rule")
        XCTAssertEqual(leaf.originatingPattern.original, "/root/alpha/deep/")
    }

    func testEqualComponentSpecificityUsesLogicalPathLength() {
        let short = makeMatch(
            ruleIdentifier: "short",
            pattern: PathPattern(
                original: "/a/x/",
                kind: .directoryPrefix
            )
        )
        let long = makeMatch(
            ruleIdentifier: "long",
            pattern: PathPattern(
                original: "/alphabet/x/",
                kind: .directoryPrefix
            )
        )

        XCTAssertTrue(
            precedence.prefers(
                long,
                ruleOrder: 1,
                over: short,
                ruleOrder: 0
            )
        )
        XCTAssertFalse(
            precedence.prefers(
                short,
                ruleOrder: 0,
                over: long,
                ruleOrder: 1
            )
        )
    }

    func testEqualLogicalPathsPreferExactPatternKind() {
        let prefix = makeMatch(
            ruleIdentifier: "prefix",
            pattern: PathPattern(
                original: "/root/item/",
                kind: .directoryPrefix
            )
        )
        let exact = makeMatch(
            ruleIdentifier: "exact",
            pattern: PathPattern(
                original: "/root/item",
                kind: .exact
            )
        )

        XCTAssertTrue(
            precedence.prefers(
                exact,
                ruleOrder: 1,
                over: prefix,
                ruleOrder: 0
            )
        )
    }

    func testEqualPatternPrecedenceUsesRuleThenPatternOrder() {
        let pattern = PathPattern(original: "/root/item", kind: .exact)
        let earlierRule = makeMatch(
            ruleIdentifier: "earlier",
            pattern: pattern
        )
        let laterRule = makeMatch(
            ruleIdentifier: "later",
            pattern: pattern
        )
        let earlierPattern = makeMatch(
            ruleIdentifier: "same-rule",
            patternIndex: 0,
            pattern: pattern
        )
        let laterPattern = makeMatch(
            ruleIdentifier: "same-rule",
            patternIndex: 1,
            pattern: pattern
        )

        XCTAssertTrue(
            precedence.prefers(
                earlierRule,
                ruleOrder: 0,
                over: laterRule,
                ruleOrder: 1
            )
        )
        XCTAssertFalse(
            precedence.prefers(
                laterRule,
                ruleOrder: 1,
                over: earlierRule,
                ruleOrder: 0
            )
        )
        XCTAssertTrue(
            precedence.prefers(
                earlierPattern,
                ruleOrder: 0,
                over: laterPattern,
                ruleOrder: 0
            )
        )
    }

    private func compileRule(
        id: String,
        category: RuleCategory = .other,
        riskLevel: RiskLevel = .safe,
        confidence: Double = 1,
        safeToDelete: Bool = true,
        patterns: [String]
    ) throws -> CompiledRule {
        try compiler.compile(
            RuleFixtures.ruleFile(
                id: id,
                application: id,
                owner: "Owly Tests",
                category: category,
                riskLevel: riskLevel,
                confidence: confidence,
                safeToDelete: safeToDelete,
                pathPatterns: patterns
            ).rule
        )
    }

    private func makeMatch(
        ruleIdentifier: String,
        patternIndex: Int = 0,
        pattern: PathPattern
    ) -> RuleMatch {
        RuleMatch(
            nodeIdentifier: "/root/item",
            matchedPath: "/root/item",
            ruleIdentifier: ruleIdentifier,
            patternIndex: patternIndex,
            matchedPattern: pattern,
            matchResult: .matched
        )
    }
}
