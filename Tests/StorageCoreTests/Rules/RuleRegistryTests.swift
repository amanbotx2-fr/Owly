import XCTest

@testable import StorageCore

final class RuleRegistryTests: XCTestCase {
    func testRegistryBuildsStableIndexesAndConstantTimeIdentifierLookup() throws {
        let rules = [
            makeRule(
                id: "first",
                application: "Developer Suite",
                author: "Owly",
                category: .cache,
                pattern: "/first"
            ),
            makeRule(
                id: "second",
                application: "Developer Suite",
                author: "Community",
                category: .logs,
                pattern: "/second"
            ),
            makeRule(
                id: "third",
                application: "Media Suite",
                author: "Owly",
                category: .cache,
                pattern: "/third"
            ),
        ]

        let registry = try RuleRegistry(rules: rules)

        XCTAssertEqual(registry.count, 3)
        XCTAssertFalse(registry.isEmpty)
        XCTAssertEqual(
            registry.index(forIdentifier: "second"),
            RuleRegistryIndex(rawValue: 1)
        )
        XCTAssertEqual(registry.rule(forIdentifier: "second"), rules[1])
        XCTAssertEqual(
            registry.compiledRule(forIdentifier: "second")?.patterns[0].pattern.original,
            "/second"
        )
        XCTAssertEqual(
            registry.metadata(forIdentifier: "second")?.identifier,
            "second"
        )
        XCTAssertNil(registry.rule(forIdentifier: "missing"))
        XCTAssertNil(registry.rule(at: RuleRegistryIndex(rawValue: 100)))
    }

    func testSecondaryIndexesPreserveRegistryOrder() throws {
        let rules = [
            makeRule(
                id: "first",
                application: "Shared",
                author: "Owly",
                category: .cache,
                pattern: "/shared/first"
            ),
            makeRule(
                id: "second",
                application: "Other",
                author: "Community",
                category: .logs,
                pattern: "/second"
            ),
            makeRule(
                id: "third",
                application: "Shared",
                author: "Owly",
                category: .cache,
                pattern: "/shared/third"
            ),
        ]
        let registry = try RuleRegistry(rules: rules)

        XCTAssertEqual(
            registry.indexes(forApplication: "Shared").map(\.rawValue),
            [0, 2]
        )
        XCTAssertEqual(
            registry.indexes(forAuthor: "Owly").map(\.rawValue),
            [0, 2]
        )
        XCTAssertEqual(
            registry.indexes(forCategory: .cache).map(\.rawValue),
            [0, 2]
        )
        XCTAssertEqual(
            registry.indexes(forPathPattern: "/shared/third").map(\.rawValue),
            [2]
        )
        XCTAssertEqual(
            registry.rules(
                at: registry.indexes(forCategory: .cache)
            ).map(\.id),
            ["first", "third"]
        )
    }

    func testRegistryRejectsDuplicateIdentifiers() {
        let first = makeRule(
            id: "duplicate",
            application: "First",
            author: "Owly",
            category: .cache,
            pattern: "/first"
        )
        let second = makeRule(
            id: "duplicate",
            application: "Second",
            author: "Owly",
            category: .logs,
            pattern: "/second"
        )

        XCTAssertThrowsError(try RuleRegistry(rules: [first, second])) { error in
            XCTAssertEqual(error as? RuleError, .duplicateRuleID("duplicate"))
        }
    }

    func testHundredsOfRulesProduceRepeatableIndexesAndMetadata() throws {
        let rules = (0..<500).map { index in
            makeRule(
                id: "rule-\(index)",
                application: "Application \(index % 10)",
                author: "Author \(index % 5)",
                category: index.isMultiple(of: 2) ? .cache : .logs,
                pattern: "/rules/\(index)"
            )
        }

        let first = try RuleRegistry(rules: rules)
        let second = try RuleRegistry(rules: rules)

        XCTAssertEqual(first.rules, second.rules)
        XCTAssertEqual(first.compiledRules, second.compiledRules)
        XCTAssertEqual(first.metadata, second.metadata)
        XCTAssertEqual(
            first.index(forIdentifier: "rule-499"),
            RuleRegistryIndex(rawValue: 499)
        )
        XCTAssertEqual(first.indexes(forApplication: "Application 7").count, 50)
        XCTAssertEqual(first.indexes(forAuthor: "Author 4").count, 100)
        XCTAssertEqual(first.indexes(forCategory: .cache).count, 250)
    }

    private func makeRule(
        id: String,
        application: String,
        author: String,
        category: RuleCategory,
        pattern: String
    ) -> Rule {
        RuleFixtures.version2RuleFile(
            id: id,
            application: application,
            owner: application,
            category: category,
            pathPatterns: [pattern],
            displayName: "\(application) Storage",
            author: author,
            description: "Storage metadata for \(application)."
        ).rule
    }
}
