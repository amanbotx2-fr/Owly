/// Builds deterministic application attribution from completed, immutable analysis data.
///
/// The engine performs no filesystem access, scanning, rule matching, precedence resolution, or
/// intelligence generation. It indexes existing intelligence and visits every scan node once.
public struct StorageAttributionEngine: Sendable {
    /// Creates a stateless attribution engine.
    public init() {}

    /// Attributes one completed ``StorageAnalysis`` by rule-authored application metadata.
    public func attribute(
        _ analysis: StorageAnalysis
    ) -> ApplicationAttributionReport {
        attribute(
            scanResult: analysis.scanResult,
            intelligenceResult: analysis.intelligenceResult
        )
    }

    /// Attributes a completed scan using only its already-generated intelligence.
    public func attribute(
        scanResult: ScanResult,
        intelligenceResult: IntelligenceResult
    ) -> ApplicationAttributionReport {
        let analyses = analysisIndex(intelligenceResult.analyses)
        var aggregation = AttributionAggregation()
        var pending = [
            PendingAttributionNode(
                node: scanResult.root,
                inheritedApplication: nil
            )
        ]

        while let current = pending.popLast() {
            let analysis = analyses[current.node.id]
            let application = applicationName(
                from: analysis,
                inheritedApplication: current.inheritedApplication
            )
            aggregation.consume(
                analysis: analysis,
                application: application,
                logicalBytes: exclusiveLogicalBytes(of: current.node)
            )
            pending.append(
                contentsOf: current.node.children.reversed().map {
                    PendingAttributionNode(
                        node: $0,
                        inheritedApplication: application
                    )
                }
            )
        }

        return aggregation.report(rootPath: scanResult.root.path)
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

    private func applicationName(
        from analysis: IntelligenceAnalysis?,
        inheritedApplication: String?
    ) -> String? {
        guard let application = analysis?.matchedRule.application, !application.isEmpty else {
            return inheritedApplication
        }
        return application
    }

    private func exclusiveLogicalBytes(of node: ScanNode) -> UInt64 {
        switch node.content {
        case .file(let metadata):
            return metadata.sizeInBytes
        case .folder(let metadata):
            let childrenBytes = node.children.reduce(into: UInt64(0)) { total, child in
                total = addingWithoutOverflow(total, logicalBytes(of: child))
            }
            return metadata.sizeInBytes >= childrenBytes
                ? metadata.sizeInBytes - childrenBytes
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

private struct PendingAttributionNode {
    let node: ScanNode
    let inheritedApplication: String?
}

private struct AttributionAggregation {
    private var totalBytes: UInt64 = 0
    private var unattributedBytes: UInt64 = 0
    private var unattributedNodes: UInt64 = 0
    private var applications: [String: ApplicationAggregation] = [:]

    mutating func consume(
        analysis: IntelligenceAnalysis?,
        application: String?,
        logicalBytes: UInt64
    ) {
        totalBytes = addingWithoutOverflow(totalBytes, logicalBytes)
        guard let application else {
            unattributedBytes = addingWithoutOverflow(unattributedBytes, logicalBytes)
            unattributedNodes = incrementingWithoutOverflow(unattributedNodes)
            return
        }

        var aggregation = applications[application, default: ApplicationAggregation()]
        if let analysis, analysis.matchedRule.application == application {
            aggregation.consumeMatched(analysis, logicalBytes: logicalBytes)
        } else {
            aggregation.consumeUnknown(logicalBytes: logicalBytes)
        }
        applications[application] = aggregation
    }

    func report(rootPath: String) -> ApplicationAttributionReport {
        ApplicationAttributionReport(
            rootPath: rootPath,
            totalBytes: totalBytes,
            unattributedBytes: unattributedBytes,
            unattributedNodes: unattributedNodes,
            applications: applications.map { name, aggregation in
                aggregation.attribution(name: name)
            }.sorted(by: applicationOrder)
        )
    }

    private func applicationOrder(
        _ first: ApplicationAttribution,
        _ second: ApplicationAttribution
    ) -> Bool {
        if first.totalBytes != second.totalBytes {
            return first.totalBytes > second.totalBytes
        }
        return first.name < second.name
    }

    private func incrementingWithoutOverflow(_ value: UInt64) -> UInt64 {
        addingWithoutOverflow(value, 1)
    }

    private func addingWithoutOverflow(_ first: UInt64, _ second: UInt64) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}

private struct ApplicationAggregation {
    private var safeBytes: UInt64 = 0
    private var reviewBytes: UInt64 = 0
    private var keepBytes: UInt64 = 0
    private var unknownBytes: UInt64 = 0
    private var recoverableBytes: UInt64 = 0
    private var matchedNodes: UInt64 = 0
    private var unknownNodes: UInt64 = 0
    private var matchedRules: Set<String> = []
    private var categories: [RuleCategory: CategoryAggregation] = [:]

    mutating func consumeMatched(
        _ analysis: IntelligenceAnalysis,
        logicalBytes: UInt64
    ) {
        matchedNodes = incrementingWithoutOverflow(matchedNodes)
        matchedRules.insert(analysis.matchedRule.id)
        recoverableBytes = addingWithoutOverflow(
            recoverableBytes,
            min(logicalBytes, analysis.estimatedRecoverableBytes)
        )

        var category = categories[analysis.category, default: CategoryAggregation()]
        category.logicalBytes = addingWithoutOverflow(category.logicalBytes, logicalBytes)
        category.matchedNodes = incrementingWithoutOverflow(category.matchedNodes)
        categories[analysis.category] = category

        switch recommendationBucket(analysis.recommendations) {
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

    mutating func consumeUnknown(logicalBytes: UInt64) {
        unknownNodes = incrementingWithoutOverflow(unknownNodes)
        unknownBytes = addingWithoutOverflow(unknownBytes, logicalBytes)
    }

    func attribution(name: String) -> ApplicationAttribution {
        let totalBytes = [safeBytes, reviewBytes, keepBytes, unknownBytes]
            .reduce(into: UInt64(0)) { total, bytes in
                total = addingWithoutOverflow(total, bytes)
            }
        let representedNodes = addingWithoutOverflow(matchedNodes, unknownNodes)
        return ApplicationAttribution(
            id: name,
            name: name,
            totalBytes: totalBytes,
            recoverableBytes: recoverableBytes,
            safeBytes: safeBytes,
            reviewBytes: reviewBytes,
            keepBytes: keepBytes,
            unknownBytes: unknownBytes,
            matchedRules: matchedRules.sorted(),
            matchedNodes: matchedNodes,
            unknownNodes: unknownNodes,
            storageCategories: categories.map { category, aggregation in
                StorageCategoryAttribution(
                    category: category,
                    name: categoryTitle(category),
                    logicalBytes: aggregation.logicalBytes,
                    matchedNodes: aggregation.matchedNodes
                )
            }.sorted(by: categoryOrder),
            coveragePercentage: percentage(matchedNodes, of: representedNodes)
        )
    }

    private func recommendationBucket(
        _ recommendations: [IntelligenceRecommendation]
    ) -> AttributionRecommendationBucket {
        var bucket = AttributionRecommendationBucket.unknown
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

    private func categoryTitle(_ category: RuleCategory) -> String {
        switch category {
        case .cache:
            "Cache"
        case .buildArtifact:
            "Build Artifacts"
        case .applicationData:
            "Application Data"
        case .developerTool:
            "Developer Tools"
        case .downloads:
            "Downloads"
        case .media:
            "Media"
        case .logs:
            "Logs"
        case .system:
            "System"
        case .userData:
            "User Data"
        case .other:
            "Other"
        }
    }

    private func categoryOrder(
        _ first: StorageCategoryAttribution,
        _ second: StorageCategoryAttribution
    ) -> Bool {
        if first.logicalBytes != second.logicalBytes {
            return first.logicalBytes > second.logicalBytes
        }
        return first.name < second.name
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

private struct CategoryAggregation {
    var logicalBytes: UInt64 = 0
    var matchedNodes: UInt64 = 0
}

private enum AttributionRecommendationBucket {
    case safe
    case review
    case keep
    case unknown
}
