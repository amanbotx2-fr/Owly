import Foundation
import StorageCore

/// Filters and orders nodes from one existing StorageAnalysis.
struct SearchOutputBuilder: Sendable {
    private static let locale = Locale(identifier: "en_US_POSIX")

    func build(
        from analysis: StorageAnalysis,
        query: String,
        filters: SearchFiltersOutput
    ) -> SearchCommandOutput {
        let canonicalQuery = canonical(query)
        let analysesByNode = analysisIndex(
            analysis.intelligenceResult.analyses
        )
        var results: [SearchResultOutput] = []
        var pendingNodes = [analysis.scanResult.root]

        while let node = pendingNodes.popLast() {
            pendingNodes.append(contentsOf: node.children.reversed())
            let intelligence = analysesByNode[node.id]

            guard
                matches(filters: filters, intelligence: intelligence),
                let relevance = relevance(
                    of: node,
                    intelligence: intelligence,
                    canonicalQuery: canonicalQuery
                )
            else {
                continue
            }

            results.append(
                makeResult(
                    node: node,
                    intelligence: intelligence,
                    relevance: relevance
                )
            )
        }

        results.sort(by: isOrderedBefore)
        return SearchCommandOutput(
            rootPath: analysis.scanResult.root.path,
            query: query,
            filters: filters,
            results: results
        )
    }

    private func analysisIndex(
        _ analyses: [IntelligenceAnalysis]
    ) -> [String: IntelligenceAnalysis] {
        var index: [String: IntelligenceAnalysis] = [:]
        index.reserveCapacity(analyses.count)
        for analysis in analyses where index[analysis.nodeIdentifier] == nil {
            index[analysis.nodeIdentifier] = analysis
        }
        return index
    }

    private func matches(
        filters: SearchFiltersOutput,
        intelligence: IntelligenceAnalysis?
    ) -> Bool {
        if let risk = filters.risk, intelligence?.riskLevel != risk {
            return false
        }
        if let category = filters.category, intelligence?.category != category {
            return false
        }
        if let owner = filters.owner {
            guard
                let intelligence,
                canonical(intelligence.ownership.owner).contains(canonical(owner))
            else {
                return false
            }
        }
        if let recommendation = filters.recommendation {
            guard
                let intelligence,
                intelligence.recommendations
                    .map(recommendationKind)
                    .contains(recommendation)
            else {
                return false
            }
        }
        return true
    }

    private func relevance(
        of node: ScanNode,
        intelligence: IntelligenceAnalysis?,
        canonicalQuery: String
    ) -> SearchMatchRelevance? {
        let canonicalName = canonical(node.name)
        if canonicalName == canonicalQuery {
            return .exactName
        }

        let values = searchableValues(node: node, intelligence: intelligence)
            .map(canonical)
        if values.contains(where: { $0.hasPrefix(canonicalQuery) }) {
            return .prefix
        }
        if values.contains(where: { $0.contains(canonicalQuery) }) {
            return .substring
        }
        return nil
    }

    private func searchableValues(
        node: ScanNode,
        intelligence: IntelligenceAnalysis?
    ) -> [String] {
        var values = [node.name, node.path]
        if let intelligence {
            values.append(intelligence.ownership.application)
            values.append(intelligence.category.rawValue)
            values.append(
                intelligence.category.rawValue.replacingOccurrences(
                    of: "-",
                    with: " "
                )
            )
        }
        return values
    }

    private func makeResult(
        node: ScanNode,
        intelligence: IntelligenceAnalysis?,
        relevance: SearchMatchRelevance
    ) -> SearchResultOutput {
        SearchResultOutput(
            path: node.path,
            name: node.name,
            nodeKind: node.content.kind,
            relevance: relevance,
            application: intelligence?.ownership.application,
            category: intelligence?.category,
            ownership: intelligence?.ownership.owner,
            recommendations: intelligence?.recommendations.map(recommendationKind) ?? [],
            risk: intelligence?.riskLevel,
            recoverableBytes: intelligence?.estimatedRecoverableBytes,
            explanation: intelligence?.explanation.summary,
            confidence: intelligence?.confidence,
            deletionSafety: deletionSafety(intelligence)
        )
    }

    private func recommendationKind(
        _ recommendation: IntelligenceRecommendation
    ) -> SearchRecommendationKind {
        switch recommendation.kind {
        case .keep:
            .keep
        case .review, .requiresManualVerification:
            .requiresReview
        case .safeToClean:
            .safeToClean
        case .systemManaged:
            .systemManaged
        }
    }

    private func deletionSafety(
        _ intelligence: IntelligenceAnalysis?
    ) -> SearchDeletionSafety? {
        guard let intelligence else {
            return nil
        }
        return intelligence.safeToDelete ? .safeToDelete : .notDeclaredSafe
    }

    private func isOrderedBefore(
        _ first: SearchResultOutput,
        _ second: SearchResultOutput
    ) -> Bool {
        if first.relevance.rank != second.relevance.rank {
            return first.relevance.rank < second.relevance.rank
        }

        let firstPath = canonical(first.path)
        let secondPath = canonical(second.path)
        if firstPath != secondPath {
            return firstPath < secondPath
        }
        return first.path < second.path
    }

    private func canonical(_ value: String) -> String {
        value.lowercased(with: Self.locale)
    }
}
