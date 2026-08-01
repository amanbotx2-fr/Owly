import Foundation
import StorageCore

/// Composes existing read-only projections into one immutable HTML report document.
struct HTMLReportBuilder: Sendable {
    private let recoverableItemLimit: Int

    init(recoverableItemLimit: Int = 10) {
        self.recoverableItemLimit = max(0, recoverableItemLimit)
    }

    func build(
        report: ReportDocument,
        from analysis: StorageAnalysis,
        ruleRuntimeReport: RuleRuntimeReport? = nil
    ) -> HTMLReportDocument {
        let analytics = StorageAnalyticsBuilder().build(from: analysis)
        let attribution = StorageAttributionEngine().attribute(analysis)
        let explanations = ExplanationBuilder().buildAll(from: analysis)
        let runtimeReport = ruleRuntimeReport ?? analysis.ruleRuntimeReport

        return HTMLReportDocument(
            report: report,
            scanCompletedAt: analysis.scanResult.completedAt,
            owlyVersion: OwlyCore.version,
            analytics: analytics,
            attribution: attribution,
            applications: applicationReports(
                attribution.applications,
                explanations: explanations
            ),
            largestRecoverableItems: largestRecoverableItems(explanations),
            warnings: orderedWarnings(analysis.scanResult.diagnostics),
            ruleSources: ruleSourceSummary(runtimeReport)
        )
    }

    private func applicationReports(
        _ applications: [ApplicationAttribution],
        explanations: [RecommendationExplanation]
    ) -> [HTMLApplicationReport] {
        var explanationsByApplication: [String: [String: RecommendationExplanation]] = [:]

        for explanation in explanations {
            guard
                let application = explanation.application,
                let identifier = explanation.matchedRuleIdentifier,
                explanationsByApplication[application]?[identifier] == nil
            else {
                continue
            }
            explanationsByApplication[application, default: [:]][identifier] = explanation
        }

        return applications.map { application in
            let indexedExplanations = explanationsByApplication[application.name] ?? [:]
            return HTMLApplicationReport(
                attribution: application,
                explanations: application.matchedRules.compactMap {
                    indexedExplanations[$0]
                }
            )
        }
    }

    private func largestRecoverableItems(
        _ explanations: [RecommendationExplanation]
    ) -> [RecommendationExplanation] {
        Array(
            explanations.filter {
                $0.recommendation == .safeToClean
                    && ($0.estimatedRecoveryBytes ?? 0) > 0
            }.sorted(by: recoverableOrder).prefix(recoverableItemLimit)
        )
    }

    private func recoverableOrder(
        _ first: RecommendationExplanation,
        _ second: RecommendationExplanation
    ) -> Bool {
        let firstBytes = first.estimatedRecoveryBytes ?? 0
        let secondBytes = second.estimatedRecoveryBytes ?? 0
        if firstBytes != secondBytes {
            return firstBytes > secondBytes
        }
        if first.matchedPath != second.matchedPath {
            return first.matchedPath < second.matchedPath
        }
        return (first.matchedRuleIdentifier ?? "") < (second.matchedRuleIdentifier ?? "")
    }

    private func orderedWarnings(
        _ warnings: [ScannerDiagnostic]
    ) -> [ScannerDiagnostic] {
        warnings.sorted {
            if $0.path != $1.path {
                return $0.path < $1.path
            }
            if $0.api.rawValue != $1.api.rawValue {
                return $0.api.rawValue < $1.api.rawValue
            }
            return $0.reason < $1.reason
        }
    }

    private func ruleSourceSummary(
        _ report: RuleRuntimeReport?
    ) -> HTMLRuleSourceSummary {
        HTMLRuleSourceSummary(
            builtInRules: count(report?.builtInRuleCount),
            rulePacks: count(report?.packReport?.compatiblePackCount),
            packRules: count(report?.packReport?.packRuleCount),
            customRules: count(report?.customRuleCount),
            overrides: count(report?.overrideCount),
            disabled: count(report?.disabledCount)
        )
    }

    private func count(_ value: Int?) -> UInt64 {
        UInt64(max(0, value ?? 0))
    }
}
