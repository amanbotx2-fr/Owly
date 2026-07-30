import XCTest

@testable import StorageCore

final class ContainersVirtualizationRulePackTests: XCTestCase {
    private let loader = RuleLoader()

    func testPackLoadsInDeterministicOrder() throws {
        let first = packRules(in: try loader.loadBundledRegistry())
        let second = packRules(in: try loader.loadBundledRegistry())

        XCTAssertEqual(first.count, 35)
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
            XCTAssertGreaterThanOrEqual(rule.confidence, 0.97, rule.id)
            XCTAssertLessThan(rule.confidence, 1, rule.id)
            XCTAssertFalse(rule.references?.isEmpty ?? true, rule.id)
        }
    }

    func testSafetyMetadataMatchesVirtualizationPolicy() throws {
        let rules = packRules(in: try loader.loadBundledRegistry())
        let rulesByID = Dictionary(
            uniqueKeysWithValues: rules.map { ($0.id, $0) }
        )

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

    func testRegistryIndexesEveryPlatformAndPattern() throws {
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
                id: "legacy-container-runtime",
                overrides: ["pathPatterns": ["/legacy-container-runtime"]]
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

private extension ContainersVirtualizationRulePackTests {
    static let expectedRuleOrder = [
        "colima-cache",
        "colima-configuration",
        "colima-default-vm",
        "colima-logs",
        "docker-buildkit-cache",
        "docker-desktop-configuration",
        "docker-desktop-logs",
        "docker-desktop-virtual-disk",
        "docker-engine-configuration",
        "docker-engine-storage",
        "lima-additional-disks",
        "lima-cache",
        "lima-configuration",
        "lima-default-instance",
        "lima-logs",
        "multipass-cache",
        "multipass-configuration",
        "multipass-instances",
        "multipass-logs",
        "orbstack-configuration",
        "orbstack-storage",
        "parallels-configuration",
        "parallels-virtual-machines",
        "podman-configuration",
        "podman-container-storage",
        "podman-machine-images",
        "podman-short-name-cache",
        "rancher-desktop-cache",
        "rancher-desktop-configuration",
        "rancher-desktop-logs",
        "rancher-desktop-vm-data",
        "utm-configuration",
        "utm-virtual-machines",
        "vmware-fusion-configuration",
        "vmware-fusion-virtual-machines",
    ]

    static let expectedRuleIDs = Set(expectedRuleOrder)

    static let registryApplications = [
        "Colima",
        "Docker Desktop",
        "Docker Engine",
        "Lima",
        "Multipass",
        "OrbStack",
        "Parallels Desktop",
        "Podman",
        "Rancher Desktop",
        "UTM",
        "VMware Fusion",
    ]

    static let safeRuleIDs = [
        "colima-cache",
        "colima-logs",
        "docker-buildkit-cache",
        "docker-desktop-logs",
        "lima-cache",
        "lima-logs",
        "multipass-cache",
        "multipass-logs",
        "podman-short-name-cache",
        "rancher-desktop-cache",
        "rancher-desktop-logs",
    ]

    static let reviewRuleIDs = [
        "colima-default-vm",
        "docker-desktop-virtual-disk",
        "docker-engine-storage",
        "lima-additional-disks",
        "lima-default-instance",
        "multipass-instances",
        "orbstack-storage",
        "parallels-virtual-machines",
        "podman-container-storage",
        "podman-machine-images",
        "rancher-desktop-vm-data",
        "utm-virtual-machines",
        "vmware-fusion-virtual-machines",
    ]

    static let protectedRuleIDs = [
        "colima-configuration",
        "docker-desktop-configuration",
        "docker-engine-configuration",
        "lima-configuration",
        "multipass-configuration",
        "orbstack-configuration",
        "parallels-configuration",
        "podman-configuration",
        "rancher-desktop-configuration",
        "utm-configuration",
        "vmware-fusion-configuration",
    ]
}
