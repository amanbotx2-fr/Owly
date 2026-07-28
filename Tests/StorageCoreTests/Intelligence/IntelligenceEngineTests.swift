import Foundation
import XCTest

@testable import StorageCore

final class IntelligenceEngineTests: XCTestCase {}

extension IntelligenceEngineTests {
    func testKnownApplicationsProduceStructuredIntelligenceFromResolvedMetadata() throws {
        let fixture = try makeKnownApplicationFixture()
        let resolutions = try IntelligenceFixtures.resolve(
            tree: fixture.tree,
            rules: [fixture.docker, fixture.xcode]
        )

        let result = try IntelligenceFixtures.engine().analyze(
            tree: fixture.tree,
            resolutions: resolutions
        )

        let xcodeAnalysis = try XCTUnwrap(result.analyses.first)
        let dockerAnalysis = try XCTUnwrap(result.analyses.last)

        assertResultEnvelope(result)
        assertXcodeAnalysis(xcodeAnalysis, rule: fixture.xcode)
        assertDockerAnalysis(dockerAnalysis)
    }

    func testStructuredIntelligenceRoundTripsThroughCodable() throws {
        let fixture = try makeKnownApplicationFixture()
        let resolutions = try IntelligenceFixtures.resolve(
            tree: fixture.tree,
            rules: [fixture.xcode]
        )
        let result = try IntelligenceFixtures.engine().analyze(
            tree: fixture.tree,
            resolutions: resolutions
        )

        let decoded = try JSONDecoder().decode(
            IntelligenceResult.self,
            from: JSONEncoder().encode(result)
        )

        XCTAssertEqual(decoded, result)
        XCTAssertEqual(Set(decoded.analyses).count, decoded.analyses.count)
    }

    func testUnknownNodesAreReportedWithoutInventedIntelligence() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let rule = try IntelligenceFixtures.compiledRule(
            id: "known-leaf",
            application: "Known Tool",
            owner: "Known Owner",
            category: .other,
            riskLevel: .review,
            safeToDelete: false,
            pattern: "/root/alpha/deep/leaf.bin"
        )
        let resolutions = try IntelligenceFixtures.resolve(
            tree: tree,
            rules: [rule]
        )

        let result = try IntelligenceFixtures.engine().analyze(
            tree: tree,
            resolutions: resolutions
        )

        XCTAssertEqual(result.analyses.map(\.matchedPath), ["/root/alpha/deep/leaf.bin"])
        XCTAssertEqual(
            result.unexplainedPaths,
            TreeFixtures.depthFirstPaths.filter {
                $0 != "/root/alpha/deep/leaf.bin"
            }
        )
    }

    func testEmptyTreeAndEmptyResolutionsProduceEmptyResult() throws {
        let result = try IntelligenceFixtures.engine().analyze(
            tree: Tree(),
            resolutions: []
        )

        XCTAssertEqual(result.analyses, [])
        XCTAssertEqual(result.explanations, [])
        XCTAssertEqual(result.recommendations, [])
        XCTAssertEqual(result.unexplainedPaths, [])
    }

    func testNonemptyTreeAndEmptyResolutionsReportEveryPathAsUnexplained() throws {
        let result = try IntelligenceFixtures.engine().analyze(
            tree: Tree(root: TreeFixtures.sampleRoot()),
            resolutions: []
        )

        XCTAssertEqual(result.analyses, [])
        XCTAssertEqual(result.explanations, [])
        XCTAssertEqual(result.recommendations, [])
        XCTAssertEqual(result.unexplainedPaths, TreeFixtures.depthFirstPaths)
    }
}

extension IntelligenceEngineTests {
    func testRepeatedAnalysisIsDeterministicAndUsesTreeOrder() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let alpha = try IntelligenceFixtures.compiledRule(
            id: "alpha",
            application: "Alpha",
            owner: "Owly Tests",
            category: .cache,
            riskLevel: .safe,
            safeToDelete: true,
            pattern: "/root/alpha"
        )
        let leaf = try IntelligenceFixtures.compiledRule(
            id: "leaf",
            application: "Leaf",
            owner: "Owly Tests",
            category: .logs,
            riskLevel: .review,
            safeToDelete: false,
            pattern: "/root/alpha/deep/leaf.bin"
        )
        let originalResolutions = try IntelligenceFixtures.resolve(
            tree: tree,
            rules: [alpha, leaf]
        )
        let reversedResolutions = Array(originalResolutions.reversed())
        let originalRoot = tree.root
        let engine = IntelligenceFixtures.engine()

        let first = try engine.analyze(
            tree: tree,
            resolutions: reversedResolutions
        )
        let second = try engine.analyze(
            tree: tree,
            resolutions: reversedResolutions
        )

        XCTAssertEqual(first, second)
        XCTAssertEqual(
            first.analyses.map(\.matchedPath),
            ["/root/alpha", "/root/alpha/deep/leaf.bin"]
        )
        XCTAssertEqual(reversedResolutions, Array(originalResolutions.reversed()))
        XCTAssertEqual(tree.root, originalRoot)
    }

    func testDuplicateResolutionIsRejected() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let rule = try IntelligenceFixtures.compiledRule(
            id: "alpha",
            application: "Alpha",
            owner: "Owly Tests",
            category: .cache,
            riskLevel: .safe,
            safeToDelete: true,
            pattern: "/root/alpha"
        )
        let resolution = IntelligenceFixtures.resolution(
            nodeIdentifier: "/root/alpha",
            matchedPath: "/root/alpha",
            rule: rule
        )

        XCTAssertThrowsError(
            try IntelligenceFixtures.engine().analyze(
                tree: tree,
                resolutions: [resolution, resolution]
            )
        ) { error in
            XCTAssertEqual(
                error as? IntelligenceError,
                .duplicateResolution(nodeIdentifier: "/root/alpha")
            )
        }
    }

    func testResolutionForMissingNodeIsRejected() throws {
        let rule = try IntelligenceFixtures.compiledRule(
            id: "missing",
            application: "Missing",
            owner: "Owly Tests",
            category: .other,
            riskLevel: .review,
            safeToDelete: false,
            pattern: "/missing"
        )
        let resolution = IntelligenceFixtures.resolution(
            nodeIdentifier: "/missing",
            matchedPath: "/missing",
            rule: rule
        )

        XCTAssertThrowsError(
            try IntelligenceFixtures.engine().analyze(
                tree: Tree(root: TreeFixtures.sampleRoot()),
                resolutions: [resolution]
            )
        ) { error in
            XCTAssertEqual(
                error as? IntelligenceError,
                .missingTreeNode(
                    nodeIdentifier: "/missing",
                    matchedPath: "/missing"
                )
            )
        }
    }

    func testResolutionPathMismatchIsRejected() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let rule = try IntelligenceFixtures.compiledRule(
            id: "alpha",
            application: "Alpha",
            owner: "Owly Tests",
            category: .cache,
            riskLevel: .safe,
            safeToDelete: true,
            pattern: "/root/alpha"
        )
        let resolution = IntelligenceFixtures.resolution(
            nodeIdentifier: "/root/alpha",
            matchedPath: "/wrong/path",
            rule: rule
        )

        XCTAssertThrowsError(
            try IntelligenceFixtures.engine().analyze(
                tree: tree,
                resolutions: [resolution]
            )
        ) { error in
            XCTAssertEqual(
                error as? IntelligenceError,
                .inconsistentResolutionPath(
                    nodeIdentifier: "/root/alpha",
                    expectedPath: "/root/alpha",
                    actualPath: "/wrong/path"
                )
            )
        }
    }
}

private extension IntelligenceEngineTests {
    struct KnownApplicationFixture {
        let tree: Tree
        let xcode: CompiledRule
        let docker: CompiledRule
    }

    func makeKnownApplicationFixture() throws -> KnownApplicationFixture {
        let xcode = try IntelligenceFixtures.compiledRule(
            id: "xcode-build-data",
            application: "Xcode",
            owner: "Apple",
            category: .buildArtifact,
            purpose: "Stores reproducible build products.",
            explanation: "Xcode recreates this data during future builds.",
            riskLevel: .safe,
            cleanupStrategy: "Remove selected build products.",
            confidence: 0.98,
            safeToDelete: true,
            pattern: "/root/alpha"
        )
        let docker = try IntelligenceFixtures.compiledRule(
            id: "docker-data",
            application: "Docker Desktop",
            owner: "Docker",
            category: .applicationData,
            purpose: "Stores Docker Desktop application data.",
            explanation: "Docker Desktop owns this persistent data.",
            riskLevel: .critical,
            cleanupStrategy: "Manage this data through Docker Desktop.",
            confidence: 0.97,
            safeToDelete: false,
            pattern: "/root/beta.txt"
        )
        return KnownApplicationFixture(
            tree: Tree(root: TreeFixtures.sampleRoot()),
            xcode: xcode,
            docker: docker
        )
    }

    func assertResultEnvelope(
        _ result: IntelligenceResult,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertEqual(result.id, IntelligenceFixtures.resultIdentifier, file: file, line: line)
        XCTAssertEqual(
            result.scanResultID,
            IntelligenceFixtures.scanResultIdentifier,
            file: file,
            line: line
        )
        XCTAssertEqual(result.generatedAt, IntelligenceFixtures.generatedAt, file: file, line: line)
        XCTAssertEqual(
            result.analyses.map(\.matchedPath),
            ["/root/alpha", "/root/beta.txt"],
            file: file,
            line: line
        )
        XCTAssertEqual(result.explanations.count, 2, file: file, line: line)
        XCTAssertEqual(result.recommendations.count, 2, file: file, line: line)
        XCTAssertEqual(
            result.unexplainedPaths,
            TreeFixtures.depthFirstPaths.filter {
                $0 != "/root/alpha" && $0 != "/root/beta.txt"
            },
            file: file,
            line: line
        )
    }

    func assertXcodeAnalysis(
        _ analysis: IntelligenceAnalysis,
        rule: CompiledRule,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertEqual(analysis.id, "/root/alpha", file: file, line: line)
        XCTAssertEqual(analysis.nodeIdentifier, "/root/alpha", file: file, line: line)
        XCTAssertEqual(analysis.matchedRule, rule.rule, file: file, line: line)
        XCTAssertEqual(analysis.ownership.application, "Xcode", file: file, line: line)
        XCTAssertEqual(analysis.ownership.owner, "Apple", file: file, line: line)
        XCTAssertEqual(analysis.category, .buildArtifact, file: file, line: line)
        XCTAssertEqual(analysis.explanation.summary, rule.rule.explanation, file: file, line: line)
        XCTAssertEqual(analysis.explanation.purpose, rule.rule.purpose, file: file, line: line)
        XCTAssertEqual(
            analysis.explanation.cleanupStrategy,
            rule.rule.cleanupStrategy,
            file: file,
            line: line
        )
        XCTAssertEqual(analysis.confidence, 0.98, file: file, line: line)
        XCTAssertEqual(analysis.riskLevel, .safe, file: file, line: line)
        XCTAssertTrue(analysis.safeToDelete, file: file, line: line)
        XCTAssertEqual(analysis.estimatedRecoverableBytes, 25, file: file, line: line)
        XCTAssertEqual(analysis.recommendations.map(\.kind), [.safeToClean], file: file, line: line)
    }

    func assertDockerAnalysis(
        _ analysis: IntelligenceAnalysis,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertEqual(analysis.ownership.application, "Docker Desktop", file: file, line: line)
        XCTAssertEqual(analysis.ownership.owner, "Docker", file: file, line: line)
        XCTAssertEqual(analysis.estimatedRecoverableBytes, 0, file: file, line: line)
        XCTAssertEqual(analysis.recommendations.map(\.kind), [.keep], file: file, line: line)
    }
}
