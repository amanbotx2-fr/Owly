import XCTest

@testable import StorageCore

final class RuleCompilerTests: XCTestCase {
    private let compiler = RuleCompiler()

    func testCompilesValidatedRuleWithStableIdentityAndIndexedPatterns() throws {
        let ruleFile = RuleFixtures.ruleFile(
            pathPatterns: [
                "~/Library/Developer/Xcode/DerivedData",
                "~/Library/Developer/Xcode/Archives/",
            ]
        )
        try RuleValidator().validate(ruleFile)

        let compiled = try compiler.compile(ruleFile.rule)

        XCTAssertEqual(compiled.id, ruleFile.id)
        XCTAssertEqual(compiled.rule, ruleFile.rule)
        XCTAssertEqual(compiled.patterns.map(\.index), [0, 1])
        XCTAssertEqual(
            compiled.patterns.map(\.pattern.original),
            ruleFile.pathPatterns
        )
        XCTAssertEqual(
            compiled.patterns.map(\.pattern.kind),
            [.exact, .directoryPrefix]
        )
    }

    func testCompilesMultipleRulesInSuppliedOrder() throws {
        let first = RuleFixtures.ruleFile(
            id: "first-rule",
            application: "First",
            pathPatterns: ["/first"]
        ).rule
        let second = RuleFixtures.ruleFile(
            id: "second-rule",
            application: "Second",
            pathPatterns: ["/second/"]
        ).rule

        let compiled = try compiler.compile([first, second])

        XCTAssertEqual(compiled.map(\.id), ["first-rule", "second-rule"])
        XCTAssertEqual(
            compiled.flatMap { $0.patterns.map(\.pattern.original) },
            ["/first", "/second/"]
        )
    }

    func testRejectsMissingPatternsAsInternalInconsistency() {
        let rule = RuleFixtures.ruleFile(pathPatterns: []).rule

        XCTAssertThrowsError(try compiler.compile(rule)) { error in
            XCTAssertEqual(
                error as? RuleResolverError,
                .missingPathPatterns(ruleID: "xcode-derived-data")
            )
        }
    }

    func testReportsRuleAndPatternIndexForInvalidPattern() {
        let rule = RuleFixtures.ruleFile(
            pathPatterns: ["/valid", "/invalid/**"]
        ).rule

        XCTAssertThrowsError(try compiler.compile(rule)) { error in
            XCTAssertEqual(
                error as? RuleResolverError,
                .invalidPathPattern(
                    ruleID: "xcode-derived-data",
                    patternIndex: 1,
                    pattern: "/invalid/**",
                    reason: .unsupportedSyntax(
                        token: "**",
                        pattern: "/invalid/**"
                    )
                )
            )
        }
    }

    func testCompilationIsDeterministicAndProducesHashableValues() throws {
        let rule = RuleFixtures.ruleFile(
            pathPatterns: ["/root", "/root/"]
        ).rule

        let first = try compiler.compile(rule)
        let second = try compiler.compile(rule)

        XCTAssertEqual(first, second)
        XCTAssertEqual(Set([first, second]).count, 1)
    }
}
