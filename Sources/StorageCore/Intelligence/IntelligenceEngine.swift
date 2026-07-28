import Foundation

/// Orchestrates deterministic storage intelligence over an immutable Tree and final resolutions.
///
/// Result identity and time metadata are injected at initialization. Analysis itself reads only
/// indexed tree nodes and ``RuleResolution`` values.
public struct IntelligenceEngine: Sendable {
    private let resultID: UUID
    private let scanResultID: UUID
    private let generatedAt: Date
    private let analyzer: IntelligenceAnalyzer

    /// Creates an immutable intelligence engine with caller-supplied result context.
    public init(
        resultID: UUID,
        scanResultID: UUID,
        generatedAt: Date,
        analyzer: IntelligenceAnalyzer = IntelligenceAnalyzer()
    ) {
        self.resultID = resultID
        self.scanResultID = scanResultID
        self.generatedAt = generatedAt
        self.analyzer = analyzer
    }

    /// Produces deterministic structured intelligence in the tree's depth-first order.
    ///
    /// Tree nodes without a final rule resolution are returned as unexplained paths.
    ///
    /// - Throws: ``IntelligenceError`` when resolutions are duplicated or inconsistent with the
    ///   supplied tree.
    public func analyze(
        tree: Tree,
        resolutions: [RuleResolution]
    ) throws -> IntelligenceResult {
        let resolutionsByNodeIdentifier = try validatedResolutionLookup(
            resolutions,
            tree: tree
        )
        var analyses: [IntelligenceAnalysis] = []
        var unexplainedPaths: [String] = []

        analyses.reserveCapacity(resolutions.count)
        unexplainedPaths.reserveCapacity(max(0, tree.count - resolutions.count))

        for node in tree.traversal.depthFirst() {
            guard let resolution = resolutionsByNodeIdentifier[node.id] else {
                unexplainedPaths.append(node.path)
                continue
            }
            analyses.append(
                try analyzer.analyze(
                    node: node,
                    resolution: resolution
                )
            )
        }

        return IntelligenceResult(
            id: resultID,
            scanResultID: scanResultID,
            generatedAt: generatedAt,
            analyses: analyses,
            explanations: analyses.map(makeLegacyExplanation(from:)),
            recommendations: analyses.flatMap(makeLegacyRecommendations(from:)),
            unexplainedPaths: unexplainedPaths
        )
    }

    private func validatedResolutionLookup(
        _ resolutions: [RuleResolution],
        tree: Tree
    ) throws -> [String: RuleResolution] {
        var resolutionsByNodeIdentifier: [String: RuleResolution] = [:]
        resolutionsByNodeIdentifier.reserveCapacity(resolutions.count)

        for resolution in resolutions {
            guard resolutionsByNodeIdentifier[resolution.nodeIdentifier] == nil else {
                throw IntelligenceError.duplicateResolution(
                    nodeIdentifier: resolution.nodeIdentifier
                )
            }
            guard tree.index.node(withID: resolution.nodeIdentifier) != nil else {
                throw IntelligenceError.missingTreeNode(
                    nodeIdentifier: resolution.nodeIdentifier,
                    matchedPath: resolution.matchedPath
                )
            }
            resolutionsByNodeIdentifier[resolution.nodeIdentifier] = resolution
        }

        return resolutionsByNodeIdentifier
    }

    private func makeLegacyExplanation(
        from analysis: IntelligenceAnalysis
    ) -> Explanation {
        Explanation(
            path: analysis.matchedPath,
            owner: analysis.ownership.application,
            purpose: analysis.explanation.purpose,
            riskLevel: analysis.riskLevel,
            removalImpact: analysis.explanation.cleanupStrategy
                ?? analysis.explanation.summary,
            confidence: analysis.confidence
        )
    }

    private func makeLegacyRecommendations(
        from analysis: IntelligenceAnalysis
    ) -> [Recommendation] {
        analysis.recommendations.map { recommendation in
            Recommendation(
                id: recommendation.id,
                title: recommendation.kind.title,
                details: recommendation.details,
                path: recommendation.path,
                riskLevel: recommendation.riskLevel,
                removalImpact: recommendation.removalImpact,
                estimatedRecoverableBytes: recommendation.estimatedRecoverableBytes
            )
        }
    }
}
