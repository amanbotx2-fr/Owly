import XCTest

@testable import StorageCore

final class RuleResolverTests: XCTestCase {
    private let compiler = RuleCompiler()
    private let resolver = RuleResolver()

    func testNoRulesReturnsNoMatches() {
        let tree = Tree(root: TreeFixtures.sampleRoot())

        XCTAssertEqual(resolver.resolve(tree: tree, rules: []), [])
    }

    func testEmptyTreeReturnsNoMatches() throws {
        let rule = try compileRule(
            id: "root-rule",
            patterns: ["/root/"]
        )

        XCTAssertEqual(resolver.resolve(tree: Tree(), rules: [rule]), [])
    }

    func testOneRuleEmitsACompleteTypedMatch() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let rule = try compileRule(
            id: "alpha-rule",
            patterns: ["/root/alpha"]
        )

        let matches = resolver.resolve(tree: tree, rules: [rule])
        let match = try XCTUnwrap(matches.first)

        XCTAssertEqual(matches.count, 1)
        XCTAssertEqual(match.nodeIdentifier, "/root/alpha")
        XCTAssertEqual(match.matchedPath, "/root/alpha")
        XCTAssertEqual(match.ruleIdentifier, "alpha-rule")
        XCTAssertEqual(match.patternIndex, 0)
        XCTAssertEqual(match.matchedPattern.original, "/root/alpha")
        XCTAssertEqual(match.matchResult, .matched)
        XCTAssertEqual(Set(matches).count, 1)
    }

    func testMultipleRulesEmitEverySuccessfulMatch() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let rootRule = try compileRule(
            id: "root-rule",
            patterns: ["/root/"]
        )
        let alphaRule = try compileRule(
            id: "alpha-rule",
            patterns: ["/root/alpha/"]
        )

        let matches = resolver.resolve(
            tree: tree,
            rules: [rootRule, alphaRule]
        )
        let leafMatches = matches.filter {
            $0.matchedPath == "/root/alpha/deep/leaf.bin"
        }

        XCTAssertEqual(
            leafMatches.map(\.ruleIdentifier),
            ["root-rule", "alpha-rule"]
        )
        XCTAssertEqual(matches.count, 12)
    }

    func testMultiplePatternsFromOneRuleCanMatchTheSameNode() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let rule = try compileRule(
            id: "nested-rule",
            patterns: [
                "/root/",
                "/root/alpha/",
                "/root/alpha/deep/leaf.bin",
            ]
        )

        let leafMatches = resolver.resolve(tree: tree, rules: [rule]).filter {
            $0.matchedPath == "/root/alpha/deep/leaf.bin"
        }

        XCTAssertEqual(leafMatches.map(\.patternIndex), [0, 1, 2])
        XCTAssertEqual(
            leafMatches.map(\.matchedPattern.original),
            [
                "/root/",
                "/root/alpha/",
                "/root/alpha/deep/leaf.bin",
            ]
        )
    }

    func testUnmatchedNodesDoNotProduceResults() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let rule = try compileRule(
            id: "beta-rule",
            patterns: ["/root/beta.txt"]
        )

        XCTAssertEqual(
            resolver.resolve(tree: tree, rules: [rule]).map(\.matchedPath),
            ["/root/beta.txt"]
        )
    }

    func testOrderingIsTreeThenRuleThenPattern() throws {
        let leaf = TreeFixtures.file(
            path: "/root/a/leaf",
            name: "leaf",
            size: 1
        )
        let alpha = TreeFixtures.folder(
            path: "/root/a",
            name: "a",
            size: 1,
            children: [leaf]
        )
        let beta = TreeFixtures.file(path: "/root/b", name: "b", size: 1)
        let root = TreeFixtures.folder(
            path: "/root",
            name: "root",
            size: 2,
            children: [beta, alpha]
        )
        let firstRule = try compileRule(
            id: "first",
            patterns: ["/root", "/root/"]
        )
        let secondRule = try compileRule(
            id: "second",
            patterns: ["/root/", "/root/a"]
        )

        let matches = resolver.resolve(
            tree: Tree(root: root),
            rules: [firstRule, secondRule]
        )
        let ordering = matches.map {
            "\($0.matchedPath)|\($0.ruleIdentifier)|\($0.patternIndex)"
        }

        XCTAssertEqual(
            ordering,
            [
                "/root|first|0",
                "/root/a|first|1",
                "/root/a|second|0",
                "/root/a|second|1",
                "/root/a/leaf|first|1",
                "/root/a/leaf|second|0",
                "/root/b|first|1",
                "/root/b|second|0",
            ]
        )
    }

    func testResolverDoesNotDeduplicateRepeatedCompiledRuleInputs() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let rule = try compileRule(
            id: "alpha-rule",
            patterns: ["/root/alpha"]
        )

        let matches = resolver.resolve(tree: tree, rules: [rule, rule])

        XCTAssertEqual(matches.count, 2)
        XCTAssertEqual(matches[0], matches[1])
    }

    func testCompiledRuleCanBeReusedWithoutMutationOrReparsing() throws {
        let root = TreeFixtures.sampleRoot()
        let tree = Tree(root: root)
        let compiled = try compileRule(
            id: "reusable-rule",
            patterns: ["/root", "/root/"]
        )
        let originalCompiledRule = compiled

        let first = resolver.resolve(tree: tree, rules: [compiled])
        let second = resolver.resolve(tree: tree, rules: [compiled])

        XCTAssertEqual(first, second)
        XCTAssertEqual(compiled, originalCompiledRule)
        XCTAssertEqual(tree.root, root)
        XCTAssertEqual(first.count, tree.count)
    }

    func testCompiledRuleWithNoPatternsProducesNoMatches() {
        let rule = RuleFixtures.ruleFile(
            id: "incomplete-rule",
            pathPatterns: ["/root"]
        ).rule
        let incomplete = CompiledRule(rule: rule, patterns: [])

        XCTAssertEqual(
            resolver.resolve(
                tree: Tree(root: TreeFixtures.sampleRoot()),
                rules: [incomplete]
            ),
            []
        )
    }

    func testLargeSyntheticTreeResolvesCompletelyAndDeterministically() throws {
        let tree = Tree(
            root: TreeFixtures.largeRoot(
                folderCount: 40,
                filesPerFolder: 20
            )
        )
        let rule = try compileRule(
            id: "large-tree-rule",
            patterns: ["/large", "/large/"]
        )

        let first = resolver.resolve(tree: tree, rules: [rule])
        let second = resolver.resolve(tree: tree, rules: [rule])

        XCTAssertEqual(first, second)
        XCTAssertEqual(first.count, tree.count)
        XCTAssertEqual(
            first.map(\.matchedPath),
            tree.traversal.depthFirst().map(\.path)
        )
        XCTAssertEqual(first.first?.patternIndex, 0)
        XCTAssertTrue(first.dropFirst().allSatisfy { $0.patternIndex == 1 })
    }

    private func compileRule(
        id: String,
        patterns: [String]
    ) throws -> CompiledRule {
        try compiler.compile(
            RuleFixtures.ruleFile(
                id: id,
                application: id,
                owner: "Owly Tests",
                pathPatterns: patterns
            ).rule
        )
    }
}
