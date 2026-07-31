import StorageCore

/// Builds read-only analytics from an existing immutable StorageAnalysis.
struct StorageAnalyticsBuilder: Sendable {
    private let topApplicationLimit: Int
    private let topRuleLimit: Int

    init(
        topApplicationLimit: Int = 10,
        topRuleLimit: Int = 10
    ) {
        self.topApplicationLimit = max(0, topApplicationLimit)
        self.topRuleLimit = max(0, topRuleLimit)
    }

    /// Aggregates every represented node once without filesystem access or rule evaluation.
    func build(from analysis: StorageAnalysis) -> StorageAnalytics {
        let analysesByNode = analysisIndex(
            analysis.intelligenceResult.analyses
        )
        var aggregation = AnalyticsAggregation()
        var pendingNodes = [analysis.scanResult.root]

        while let node = pendingNodes.popLast() {
            pendingNodes.append(contentsOf: node.children.reversed())
            aggregation.consume(
                analysis: analysesByNode[node.id],
                logicalBytes: exclusiveLogicalBytes(of: node)
            )
        }

        return aggregation.analytics(
            topApplicationLimit: topApplicationLimit,
            topRuleLimit: topRuleLimit,
            ruleRuntimeReport: analysis.ruleRuntimeReport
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

    private func exclusiveLogicalBytes(of node: ScanNode) -> UInt64 {
        switch node.content {
        case .file(let metadata):
            return metadata.sizeInBytes
        case .folder(let metadata):
            let childBytes = node.children.reduce(into: UInt64(0)) { total, child in
                total = addingWithoutOverflow(total, logicalBytes(of: child))
            }
            return metadata.sizeInBytes >= childBytes
                ? metadata.sizeInBytes - childBytes
                : 0
        }
    }

    private func logicalBytes(of node: ScanNode) -> UInt64 {
        switch node.content {
        case .file(let metadata):
            metadata.sizeInBytes
        case .folder(let metadata):
            metadata.sizeInBytes
        }
    }

    private func addingWithoutOverflow(_ first: UInt64, _ second: UInt64) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}

private struct AnalyticsAggregation {
    private var recognizedNodes: UInt64 = 0
    private var unknownNodes: UInt64 = 0
    private var detectedApplications: [String] = []
    private var applicationTotals: [String: ApplicationTotal] = [:]
    private var ruleMatchCounts: [String: UInt64] = [:]
    private var safeBytes: UInt64 = 0
    private var reviewBytes: UInt64 = 0
    private var keepBytes: UInt64 = 0
    private var unknownBytes: UInt64 = 0

    mutating func consume(
        analysis: IntelligenceAnalysis?,
        logicalBytes: UInt64
    ) {
        guard let analysis else {
            unknownNodes = incrementingWithoutOverflow(unknownNodes)
            unknownBytes = addingWithoutOverflow(unknownBytes, logicalBytes)
            return
        }

        recognizedNodes = incrementingWithoutOverflow(recognizedNodes)
        consumeApplication(analysis, logicalBytes: logicalBytes)
        ruleMatchCounts[analysis.matchedRule.id] = incrementingWithoutOverflow(
            ruleMatchCounts[analysis.matchedRule.id, default: 0]
        )

        switch recommendationBucket(for: analysis.recommendations) {
        case .safe:
            safeBytes = addingWithoutOverflow(safeBytes, logicalBytes)
        case .review:
            reviewBytes = addingWithoutOverflow(reviewBytes, logicalBytes)
        case .keep:
            keepBytes = addingWithoutOverflow(keepBytes, logicalBytes)
        case .unknown:
            unknownBytes = addingWithoutOverflow(unknownBytes, logicalBytes)
        }
    }

    func analytics(
        topApplicationLimit: Int,
        topRuleLimit: Int,
        ruleRuntimeReport: RuleRuntimeReport?
    ) -> StorageAnalytics {
        let applications = applicationTotals.map { application, total in
            ApplicationStatistics(
                application: application,
                recognizedNodes: total.recognizedNodes,
                logicalBytes: total.logicalBytes
            )
        }
        let largestApplications = topElements(
            applications,
            limit: topApplicationLimit,
            orderedBefore: applicationOrder
        )
        let ruleMatches = ruleMatchCounts.map { identifier, count in
            RuleMatchStatistics(
                ruleIdentifier: identifier,
                matchCount: count
            )
        }
        let totalNodes = addingWithoutOverflow(recognizedNodes, unknownNodes)

        return StorageAnalytics(
            detectedApplications: detectedApplications,
            largestApplications: largestApplications,
            rules: RuleStatistics(
                matchedRuleCount: UInt64(ruleMatchCounts.count),
                totalMatchCount: ruleMatchCounts.values.reduce(into: UInt64(0)) {
                    $0 = addingWithoutOverflow($0, $1)
                },
                mostCommonRules: topElements(
                    ruleMatches,
                    limit: topRuleLimit,
                    orderedBefore: ruleOrder
                )
            ),
            coverage: CoverageStatistics(
                recognizedNodes: recognizedNodes,
                unknownNodes: unknownNodes,
                percentage: percentage(recognizedNodes, of: totalNodes)
            ),
            recommendations: RecommendationStatistics(
                safeBytes: safeBytes,
                reviewBytes: reviewBytes,
                keepBytes: keepBytes,
                unknownBytes: unknownBytes
            ),
            ruleRuntimeReport: ruleRuntimeReport
        )
    }

    private mutating func consumeApplication(
        _ analysis: IntelligenceAnalysis,
        logicalBytes: UInt64
    ) {
        let application = analysis.matchedRule.application
        guard !application.isEmpty else {
            return
        }

        if applicationTotals[application] == nil {
            detectedApplications.append(application)
        }
        var total = applicationTotals[application, default: ApplicationTotal()]
        total.recognizedNodes = incrementingWithoutOverflow(total.recognizedNodes)
        total.logicalBytes = addingWithoutOverflow(total.logicalBytes, logicalBytes)
        applicationTotals[application] = total
    }

    private func recommendationBucket(
        for recommendations: [IntelligenceRecommendation]
    ) -> RecommendationBucket {
        var bucket = RecommendationBucket.unknown

        for recommendation in recommendations {
            switch recommendation.kind {
            case .keep, .systemManaged:
                return .keep
            case .review, .requiresManualVerification:
                bucket = .review
            case .safeToClean where bucket == .unknown:
                bucket = .safe
            case .safeToClean:
                break
            }
        }
        return bucket
    }

    private func applicationOrder(
        _ first: ApplicationStatistics,
        _ second: ApplicationStatistics
    ) -> Bool {
        if first.logicalBytes != second.logicalBytes {
            return first.logicalBytes > second.logicalBytes
        }
        return first.application < second.application
    }

    private func ruleOrder(
        _ first: RuleMatchStatistics,
        _ second: RuleMatchStatistics
    ) -> Bool {
        if first.matchCount != second.matchCount {
            return first.matchCount > second.matchCount
        }
        return first.ruleIdentifier < second.ruleIdentifier
    }

    private func topElements<Element>(
        _ elements: [Element],
        limit: Int,
        orderedBefore: (Element, Element) -> Bool
    ) -> [Element] {
        guard limit > 0 else {
            return []
        }

        var result: [Element] = []
        result.reserveCapacity(min(limit, elements.count))

        for element in elements {
            let insertionIndex =
                result.firstIndex {
                    orderedBefore(element, $0)
                } ?? result.endIndex
            guard insertionIndex < limit else {
                continue
            }
            result.insert(element, at: insertionIndex)
            if result.count > limit {
                result.removeLast()
            }
        }
        return result
    }

    private func percentage(_ numerator: UInt64, of denominator: UInt64) -> Double {
        guard denominator > 0 else {
            return 0
        }
        let ratio = min(1, Double(numerator) / Double(denominator))
        return (ratio * 10_000).rounded() / 100
    }

    private func incrementingWithoutOverflow(_ value: UInt64) -> UInt64 {
        addingWithoutOverflow(value, 1)
    }

    private func addingWithoutOverflow(_ first: UInt64, _ second: UInt64) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}

private struct ApplicationTotal {
    var recognizedNodes: UInt64 = 0
    var logicalBytes: UInt64 = 0
}

private enum RecommendationBucket {
    case safe
    case review
    case keep
    case unknown
}
