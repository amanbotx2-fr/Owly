import Foundation
import XCTest

@testable import StorageCLI

final class RuleFixtureHarnessMismatchTests: XCTestCase {
    func testEveryOptionalExpectationEmitsItsStableMismatchDiagnostic() throws {
        let workspace = try RuleFixtureWorkspace()
        try workspace.writeRule(
            id: "fixture-cache",
            path: "/fixture-harness/cache",
            recommendation: "safe",
            category: "cache",
            confidence: 0.95,
            description: "Synthetic cache storage for mismatch tests."
        )
        try workspace.writeFixtures(mismatchFixtures())

        let execution = try waitForCLIResult {
            await workspace.makeCLI().run(arguments: [
                "validate-rules", workspace.rulesDirectory.path,
                "--run-tests", "--json",
            ])
        }
        let output = try JSONDecoder().decode(
            RuleFixtureCommandOutput.self,
            from: Data(execution.output.utf8)
        )

        XCTAssertEqual(execution.exitCode, .validationFailed)
        XCTAssertEqual(output.failed, 8)
        XCTAssertEqual(
            output.results.flatMap(\.diagnostics).map(\.code),
            expectedDiagnosticCodes()
        )
    }

    private func mismatchFixtures() -> [[String: Any]] {
        [
            fixture("winner", expectation: ["winningRule": "another-rule"]),
            fixture("pattern", expectation: ["patternKind": "directory-prefix"]),
            fixture("category", expectation: ["category": "media"]),
            fixture("recommendation", expectation: ["recommendation": "keep"]),
            fixture("risk", expectation: ["risk": "critical"]),
            fixture("confidence", expectation: ["confidence": 0.5]),
            fixture(
                "provenance",
                expectation: [
                    "provenance": ["source": "built-in"]
                ]),
            fixture(
                "explanation",
                expectation: [
                    "explanation": ["reason": "A different reason."]
                ]),
        ]
    }

    private func fixture(
        _ name: String,
        expectation: [String: Any]
    ) -> [String: Any] {
        var expectation = expectation
        expectation["matches"] = true
        expectation["winningRule"] = expectation["winningRule"] ?? "fixture-cache"
        return [
            "name": name,
            "path": "/fixture-harness/cache",
            "expect": expectation,
        ]
    }

    private func expectedDiagnosticCodes() -> [String] {
        [
            "winning-rule-mismatch",
            "pattern-kind-mismatch",
            "category-mismatch",
            "recommendation-mismatch",
            "risk-mismatch",
            "confidence-mismatch",
            "provenance-mismatch",
            "explanation-mismatch",
        ]
    }
}
