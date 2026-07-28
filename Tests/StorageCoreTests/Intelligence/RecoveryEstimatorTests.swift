import XCTest

@testable import StorageCore

final class RecoveryEstimatorTests: XCTestCase {
    func testSafeFileUsesLogicalSize() throws {
        let node = TreeFixtures.file(
            path: "/cache.bin",
            name: "cache.bin",
            size: 4_096
        )
        let resolution = try makeResolution(
            node: node,
            safeToDelete: true
        )

        XCTAssertEqual(
            RecoveryEstimator().estimate(
                for: node,
                resolution: resolution
            ),
            4_096
        )
    }

    func testSafeFolderUsesAggregatedLogicalSize() throws {
        let node = TreeFixtures.folder(
            path: "/cache",
            name: "cache",
            size: 8_192,
            children: [
                TreeFixtures.file(
                    path: "/cache/item",
                    name: "item",
                    size: 8_192
                )
            ]
        )
        let resolution = try makeResolution(
            node: node,
            safeToDelete: true
        )

        XCTAssertEqual(
            RecoveryEstimator().estimate(
                for: node,
                resolution: resolution
            ),
            8_192
        )
    }

    func testUnsafeRuleAlwaysProducesZero() throws {
        let node = TreeFixtures.file(
            path: "/protected",
            name: "protected",
            size: 10_000
        )
        let resolution = try makeResolution(
            node: node,
            safeToDelete: false,
            declaredEstimate: 5_000
        )

        XCTAssertEqual(
            RecoveryEstimator().estimate(
                for: node,
                resolution: resolution
            ),
            0
        )
    }

    func testDeclaredRecoveryEstimateCapsLogicalSize() throws {
        let node = TreeFixtures.file(
            path: "/cache.bin",
            name: "cache.bin",
            size: 4_096
        )
        let resolution = try makeResolution(
            node: node,
            safeToDelete: true,
            declaredEstimate: 1_024
        )

        XCTAssertEqual(
            RecoveryEstimator().estimate(
                for: node,
                resolution: resolution
            ),
            1_024
        )
    }

    func testDeclaredEstimateCannotExceedNodeLogicalSize() throws {
        let node = TreeFixtures.file(
            path: "/cache.bin",
            name: "cache.bin",
            size: 4_096
        )
        let resolution = try makeResolution(
            node: node,
            safeToDelete: true,
            declaredEstimate: 8_192
        )
        let estimator = RecoveryEstimator()

        let first = estimator.estimate(
            for: node,
            resolution: resolution
        )
        let second = estimator.estimate(
            for: node,
            resolution: resolution
        )

        XCTAssertEqual(first, 4_096)
        XCTAssertEqual(first, second)
    }

    func testZeroSizeProducesZero() throws {
        let node = TreeFixtures.file(
            path: "/empty",
            name: "empty",
            size: 0
        )
        let resolution = try makeResolution(
            node: node,
            safeToDelete: true
        )

        XCTAssertEqual(
            RecoveryEstimator().estimate(
                for: node,
                resolution: resolution
            ),
            0
        )
    }

    private func makeResolution(
        node: ScanNode,
        safeToDelete: Bool,
        declaredEstimate: UInt64? = nil
    ) throws -> RuleResolution {
        let rule = try IntelligenceFixtures.compiledRule(
            id: "recovery-rule",
            application: "Recovery App",
            owner: "Recovery Owner",
            category: .cache,
            riskLevel: .safe,
            safeToDelete: safeToDelete,
            pattern: node.path,
            estimatedRecoverableBytes: declaredEstimate
        )
        return IntelligenceFixtures.resolution(
            nodeIdentifier: node.id,
            matchedPath: node.path,
            rule: rule
        )
    }
}
