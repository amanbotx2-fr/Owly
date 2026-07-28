import XCTest

@testable import StorageCore

final class RuleConflictResolverTests: XCTestCase {
    private let compiler = RuleCompiler()
    private let conflictResolver = RuleConflictResolver()
    private let matchResolver = RuleResolver()

    func testMultipleMatchesRetainAllDiscardedDiagnosticsInStableOrder() throws {
        let broad = try compileRule(id: "broad", patterns: ["/root/"])
        let narrow = try compileRule(
            id: "narrow",
            patterns: ["/root/alpha/"]
        )
        let exact = try compileRule(
            id: "exact",
            patterns: ["/root/alpha/deep/leaf.bin"]
        )
        let rules = [broad, narrow, exact]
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

        XCTAssertEqual(leaf.resolvedRuleIdentifier, "exact")
        XCTAssertEqual(
            leaf.discardedMatches.map(\.ruleIdentifier),
            ["broad", "narrow"]
        )
        XCTAssertEqual(
            [leaf.originatingMatch] + leaf.discardedMatches,
            [
                matches.first {
                    $0.ruleIdentifier == "exact" && $0.matchedPath == leaf.matchedPath
                },
                matches.first {
                    $0.ruleIdentifier == "broad" && $0.matchedPath == leaf.matchedPath
                },
                matches.first {
                    $0.ruleIdentifier == "narrow" && $0.matchedPath == leaf.matchedPath
                },
            ].compactMap { $0 }
        )
    }

    func testResolutionOrderingFollowsFirstNodeAppearance() throws {
        let root = try compileRule(id: "root", patterns: ["/root"])
        let descendants = try compileRule(
            id: "descendants",
            patterns: ["/root/"]
        )
        let rules = [descendants, root]
        let matches = matchResolver.resolve(
            tree: Tree(root: TreeFixtures.sampleRoot()),
            rules: rules
        )

        let resolutions = try conflictResolver.resolve(
            matches: matches,
            rules: rules
        )

        XCTAssertEqual(
            resolutions.map(\.matchedPath),
            TreeFixtures.depthFirstPaths
        )
    }

    func testRepeatedResolutionIsDeterministicAndDoesNotMutateInputs() throws {
        let broad = try compileRule(id: "broad", patterns: ["/root/"])
        let exact = try compileRule(
            id: "exact",
            patterns: ["/root/alpha/deep/leaf.bin"]
        )
        let rules = [broad, exact]
        let matches = matchResolver.resolve(
            tree: Tree(root: TreeFixtures.sampleRoot()),
            rules: rules
        )
        let originalRules = rules
        let originalMatches = matches

        let first = try conflictResolver.resolve(
            matches: matches,
            rules: rules
        )
        let second = try conflictResolver.resolve(
            matches: matches,
            rules: rules
        )

        XCTAssertEqual(first, second)
        XCTAssertEqual(matches, originalMatches)
        XCTAssertEqual(rules, originalRules)
        XCTAssertEqual(Set(first).count, first.count)
    }

    func testNoMatchesProducesNoResolutions() throws {
        let rule = try compileRule(id: "unused", patterns: ["/unused"])

        XCTAssertEqual(
            try conflictResolver.resolve(matches: [], rules: [rule]),
            []
        )
    }

    func testLargeSyntheticRuleSetSelectsMostSpecificRule() throws {
        let ruleCount = 256
        var currentPath = "/large"
        var rules: [CompiledRule] = []

        for index in 0..<ruleCount {
            currentPath += "/segment-\(index)"
            rules.append(
                try compileRule(
                    id: "rule-\(index)",
                    patterns: ["\(currentPath)/"]
                )
            )
        }

        let nodePath = "\(currentPath)/leaf"
        let tree = Tree(
            root: TreeFixtures.file(
                path: nodePath,
                name: "leaf",
                size: 1
            )
        )
        let matches = matchResolver.resolve(tree: tree, rules: rules)

        let resolutions = try conflictResolver.resolve(
            matches: matches,
            rules: rules
        )
        let resolution = try XCTUnwrap(resolutions.first)

        XCTAssertEqual(matches.count, ruleCount)
        XCTAssertEqual(resolutions.count, 1)
        XCTAssertEqual(resolution.resolvedRuleIdentifier, "rule-255")
        XCTAssertEqual(resolution.discardedMatches.count, ruleCount - 1)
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
