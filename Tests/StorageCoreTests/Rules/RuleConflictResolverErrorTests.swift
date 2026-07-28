import XCTest

@testable import StorageCore

final class RuleConflictResolverErrorTests: XCTestCase {
    private let compiler = RuleCompiler()
    private let conflictResolver = RuleConflictResolver()

    func testRejectsMissingCompiledRule() throws {
        let pattern = try PathPatternParser().parse("/root")
        let match = makeMatch(
            ruleIdentifier: "missing",
            pattern: pattern
        )

        XCTAssertThrowsError(
            try conflictResolver.resolve(matches: [match], rules: [])
        ) { error in
            XCTAssertEqual(
                error as? RuleConflictResolverError,
                .missingCompiledRule(ruleIdentifier: "missing")
            )
        }
    }

    func testRejectsInvalidPatternReferenceAndNonmatchingInput() throws {
        let rule = try compileRule(id: "root", patterns: ["/root"])
        let pattern = rule.patterns[0].pattern
        let invalidReference = makeMatch(
            ruleIdentifier: rule.id,
            patternIndex: 1,
            pattern: pattern
        )
        let nonmatching = makeMatch(
            ruleIdentifier: rule.id,
            pattern: pattern,
            matchResult: .notMatched
        )

        XCTAssertThrowsError(
            try conflictResolver.resolve(
                matches: [invalidReference],
                rules: [rule]
            )
        ) { error in
            XCTAssertEqual(
                error as? RuleConflictResolverError,
                .invalidPatternReference(
                    ruleIdentifier: "root",
                    patternIndex: 1
                )
            )
        }
        XCTAssertThrowsError(
            try conflictResolver.resolve(
                matches: [nonmatching],
                rules: [rule]
            )
        ) { error in
            XCTAssertEqual(
                error as? RuleConflictResolverError,
                .nonMatchingInput(
                    ruleIdentifier: "root",
                    patternIndex: 0
                )
            )
        }
    }

    func testRejectsDuplicateRuleIdentifiersAndInconsistentNodePaths() throws {
        let rule = try compileRule(id: "root", patterns: ["/root"])
        let first = makeMatch(
            nodeIdentifier: "shared-node",
            matchedPath: "/root",
            ruleIdentifier: rule.id,
            pattern: rule.patterns[0].pattern
        )
        let second = makeMatch(
            nodeIdentifier: "shared-node",
            matchedPath: "/other",
            ruleIdentifier: rule.id,
            pattern: rule.patterns[0].pattern
        )

        XCTAssertThrowsError(
            try conflictResolver.resolve(
                matches: [first],
                rules: [rule, rule]
            )
        ) { error in
            XCTAssertEqual(
                error as? RuleConflictResolverError,
                .duplicateCompiledRuleIdentifier("root")
            )
        }
        XCTAssertThrowsError(
            try conflictResolver.resolve(
                matches: [first, second],
                rules: [rule]
            )
        ) { error in
            XCTAssertEqual(
                error as? RuleConflictResolverError,
                .inconsistentNodePath(
                    nodeIdentifier: "shared-node",
                    expectedPath: "/root",
                    actualPath: "/other"
                )
            )
        }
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

    private func makeMatch(
        nodeIdentifier: String = "/root",
        matchedPath: String = "/root",
        ruleIdentifier: String,
        patternIndex: Int = 0,
        pattern: PathPattern,
        matchResult: MatchResult = .matched
    ) -> RuleMatch {
        RuleMatch(
            nodeIdentifier: nodeIdentifier,
            matchedPath: matchedPath,
            ruleIdentifier: ruleIdentifier,
            patternIndex: patternIndex,
            matchedPattern: pattern,
            matchResult: matchResult
        )
    }
}
