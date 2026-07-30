import XCTest

@testable import StorageCore

final class AIMLRulePackTests: XCTestCase {
    private let loader = RuleLoader()

    func testPackLoadsInDeterministicOrder() throws {
        let first = packRules(in: try loader.loadBundledRegistry())
        let second = packRules(in: try loader.loadBundledRegistry())

        XCTAssertEqual(first.count, 22)
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.map(\.id), Self.expectedRuleOrder)
    }

    func testEveryRuleHasCompleteVersionTwoMetadataAndExplanation() throws {
        let rules = packRules(in: try loader.loadBundledRegistry())

        for rule in rules {
            XCTAssertEqual(rule.schemaVersion, .version2, rule.id)
            XCTAssertFalse(rule.displayName.isEmpty, rule.id)
            XCTAssertFalse(rule.application.isEmpty, rule.id)
            XCTAssertEqual(rule.version, "1.0.0", rule.id)
            XCTAssertEqual(rule.author, "Owly contributors", rule.id)
            XCTAssertFalse(rule.owner.isEmpty, rule.id)
            XCTAssertFalse(rule.description.isEmpty, rule.id)
            XCTAssertFalse(rule.purpose.isEmpty, rule.id)
            XCTAssertFalse(rule.explanation.isEmpty, rule.id)
            XCTAssertFalse(rule.cleanupStrategy?.isEmpty ?? true, rule.id)
            XCTAssertEqual(rule.supportedMacOSVersions.minimum, "13.0", rule.id)
            XCTAssertNil(rule.supportedMacOSVersions.maximum, rule.id)
            XCTAssertGreaterThanOrEqual(rule.confidence, 0.92, rule.id)
            XCTAssertLessThan(rule.confidence, 1, rule.id)
            XCTAssertFalse(rule.references?.isEmpty ?? true, rule.id)
        }
    }

    func testSafetyMetadataMatchesAIMLPolicy() throws {
        let rules = packRules(in: try loader.loadBundledRegistry())
        let rulesByID = Dictionary(
            uniqueKeysWithValues: rules.map { ($0.id, $0) }
        )
        let classifiedRuleIDs = Set(
            Self.safeRuleIDs + Self.reviewRuleIDs + Self.protectedRuleIDs
        )

        XCTAssertEqual(classifiedRuleIDs, Self.expectedRuleIDs)
        assertRules(
            Self.safeRuleIDs,
            in: rulesByID,
            riskLevel: .safe,
            safeToDelete: true
        )
        assertRules(
            Self.reviewRuleIDs,
            in: rulesByID,
            riskLevel: .review,
            safeToDelete: false
        )
        assertRules(
            Self.protectedRuleIDs,
            in: rulesByID,
            riskLevel: .critical,
            safeToDelete: false
        )
    }

    func testRegistryIndexesEveryToolAndPattern() throws {
        let registry = try loader.loadBundledRegistry()

        for application in Self.registryApplications {
            let indexes = registry.indexes(forApplication: application)

            XCTAssertFalse(indexes.isEmpty, application)
            XCTAssertEqual(indexes, indexes.sorted(), application)
            XCTAssertTrue(
                registry.rules(at: indexes).allSatisfy {
                    $0.application == application
                },
                application
            )
        }

        for identifier in Self.expectedRuleOrder {
            let rule = try XCTUnwrap(
                registry.rule(forIdentifier: identifier),
                identifier
            )
            let compiled = try XCTUnwrap(
                registry.compiledRule(forIdentifier: identifier),
                identifier
            )

            XCTAssertEqual(
                compiled.patterns.map(\.pattern.original),
                rule.pathPatterns,
                identifier
            )
            for pattern in rule.pathPatterns {
                XCTAssertEqual(
                    registry.rules(
                        at: registry.indexes(forPathPattern: pattern)
                    ).map(\.id),
                    [identifier],
                    pattern
                )
            }
        }
    }

    func testPackHasNoDuplicateIdentifiersOrPatterns() throws {
        let registry = try loader.loadBundledRegistry()
        let identifiers = registry.rules.map(\.id)
        let patterns = registry.rules.flatMap(\.pathPatterns)

        XCTAssertEqual(Set(identifiers).count, identifiers.count)
        XCTAssertEqual(Set(patterns).count, patterns.count)
        XCTAssertTrue(loader.bundledRulesValidationReport().isValid)
    }

    func testVersionOneRuleRemainsCompatibleWithExpandedPack() throws {
        let bundled = try loader.loadBundledRegistry()
        let legacy = try loader.loadRule(
            from: RuleFixtures.jsonData(
                id: "legacy-ai-tool",
                overrides: ["pathPatterns": ["/legacy-ai-tool"]]
            )
        )
        let combined = try RuleRegistry(rules: bundled.rules + [legacy])

        XCTAssertEqual(combined.count, bundled.count + 1)
        XCTAssertEqual(
            combined.metadata(forIdentifier: legacy.id)?.version,
            RuleSchema.version1MetadataVersion
        )
    }

    private func packRules(in registry: RuleRegistry) -> [Rule] {
        registry.rules.filter {
            Self.expectedRuleIDs.contains($0.id)
        }
    }

    private func assertRules(
        _ identifiers: [String],
        in rulesByID: [String: Rule],
        riskLevel: RiskLevel,
        safeToDelete: Bool
    ) {
        for identifier in identifiers {
            XCTAssertEqual(rulesByID[identifier]?.riskLevel, riskLevel, identifier)
            XCTAssertEqual(
                rulesByID[identifier]?.safeToDelete,
                safeToDelete,
                identifier
            )
        }
    }
}

private extension AIMLRulePackTests {
    static let expectedRuleOrder = [
        "a1111-checkpoints",
        "a1111-configuration",
        "a1111-embeddings",
        "a1111-loras",
        "comfyui-desktop-configuration",
        "hugging-face-authentication",
        "hugging-face-xet-cache",
        "invokeai-configuration",
        "invokeai-databases",
        "invokeai-download-cache",
        "invokeai-models",
        "lm-studio-configuration",
        "lm-studio-models",
        "ollama-cache",
        "ollama-configuration",
        "ollama-logs",
        "ollama-models",
        "open-webui-data",
        "pytorch-hub-cache",
        "tensorflow-hub-cache",
        "transformers-legacy-cache",
        "whisper-model-cache",
    ]

    static let expectedRuleIDs = Set(expectedRuleOrder)

    static let registryApplications = [
        "ComfyUI",
        "Hugging Face Hub",
        "InvokeAI",
        "LM Studio",
        "Ollama",
        "Open WebUI",
        "PyTorch Hub",
        "Stable Diffusion WebUI (AUTOMATIC1111)",
        "TensorFlow Hub",
        "Transformers",
        "Whisper",
    ]

    static let safeRuleIDs = [
        "hugging-face-xet-cache",
        "invokeai-download-cache",
        "ollama-cache",
        "ollama-logs",
    ]

    static let reviewRuleIDs = [
        "a1111-checkpoints",
        "a1111-embeddings",
        "a1111-loras",
        "invokeai-models",
        "lm-studio-models",
        "ollama-models",
        "pytorch-hub-cache",
        "tensorflow-hub-cache",
        "transformers-legacy-cache",
        "whisper-model-cache",
    ]

    static let protectedRuleIDs = [
        "a1111-configuration",
        "comfyui-desktop-configuration",
        "hugging-face-authentication",
        "invokeai-configuration",
        "invokeai-databases",
        "lm-studio-configuration",
        "ollama-configuration",
        "open-webui-data",
    ]
}
