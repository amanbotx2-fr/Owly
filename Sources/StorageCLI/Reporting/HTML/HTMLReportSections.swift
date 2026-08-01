import Foundation
import StorageCore

// swiftlint:disable line_length

/// Renders semantic report sections from a completed immutable HTML projection.
struct HTMLReportSections: Sendable {
    let document: HTMLReportDocument

    func render() -> String {
        [
            overview(),
            storageSummary(),
            applications(),
            largestRecoverableItems(),
            ruleAnalytics(),
            storageAttribution(),
            warnings(),
        ].joined(separator: "\n")
    }

    private func overview() -> String {
        let report = document.report
        let analytics = document.analytics
        let values = [
            ("Scan path", report.metadata.scannedPath),
            ("Scan date", formattedDate(document.scanCompletedAt)),
            ("Owly version", document.owlyVersion),
            ("Total storage", bytes(report.storage.logicalBytes)),
            ("Recoverable", bytes(report.storage.recoverableBytes)),
            ("Coverage", percent(analytics.coverage.percentage)),
            ("Applications", count(document.applications.count)),
            ("Rules matched", count(analytics.rules.matchedRuleCount)),
            ("Unknown storage", bytes(analytics.recommendations.unknownBytes)),
        ]
        return section(
            identifier: "overview",
            title: "Overview",
            body: definitionGrid(values, cssClass: "overview-list")
        )
    }

    private func storageSummary() -> String {
        let values = document.analytics.recommendations
        let cards = [
            metricCard(
                "Recoverable", bytes(document.report.storage.recoverableBytes), tone: "safe"),
            metricCard("Safe", bytes(values.safeBytes), tone: "safe"),
            metricCard("Review", bytes(values.reviewBytes), tone: "review"),
            metricCard("Keep", bytes(values.keepBytes), tone: "keep"),
            metricCard("Unknown", bytes(values.unknownBytes), tone: "unknown"),
        ].joined(separator: "\n")
        let charts = HTMLCharts()
        let chartContent = [
            #"<div class="chart-grid">"#,
            chartPanel("Recommendation distribution", chart: charts.recommendationDonut(values)),
            chartPanel("Storage classification", chart: charts.storageStack(values)),
            "</div>",
        ].joined(separator: "\n")
        return section(
            identifier: "storage-summary",
            title: "Storage Summary",
            body: #"<div class="storage-metrics">\#(cards)</div>\#(chartContent)"#
        )
    }
}

private extension HTMLReportSections {
    private func applications() -> String {
        let body: String
        if document.applications.isEmpty {
            body = emptyState("No applications were recognized in this analysis.")
        } else {
            body =
                #"<div class="applications">\#(document.applications.map(application).joined(separator: "\n"))</div>"#
        }
        return section(
            identifier: "applications",
            title: "Application Breakdown",
            note:
                "Expand an application to inspect category totals, matched rules, and existing explanation evidence.",
            body: body
        )
    }

    private func application(_ report: HTMLApplicationReport) -> String {
        let attribution = report.attribution
        let searchValue = HTMLEscaping.searchValue(
            [attribution.name] + attribution.matchedRules
                + report.explanations.flatMap {
                    [$0.displayName, $0.reason, $0.rationale].compactMap { $0 }
                }
        )
        return [
            #"<details class="application" data-searchable="\#(searchValue)">"#,
            #"<summary aria-label="Expand \#(HTMLEscaping.text(attribution.name)) storage details">"#,
            #"<h3 class="application-name">\#(HTMLEscaping.text(attribution.name))</h3>"#,
            summaryValue("Total", value: bytes(attribution.totalBytes)),
            summaryValue("Recoverable", value: bytes(attribution.recoverableBytes)),
            summaryValue("Coverage", value: percent(attribution.coveragePercentage)),
            summaryValue("Matched rules", value: count(attribution.matchedRules.count)),
            "</summary>",
            #"<div class="application-body">"#,
            #"<div class="application-columns">"#,
            applicationStorage(attribution),
            applicationExplanations(report.explanations),
            "</div>",
            "</div>",
            "</details>",
        ].joined(separator: "\n")
    }

    private func applicationStorage(_ attribution: ApplicationAttribution) -> String {
        let categories = attribution.storageCategories.map {
            definitionItem($0.name, value: bytes($0.logicalBytes))
        }.joined(separator: "\n")
        let rules = attribution.matchedRules.map {
            "<li>\(HTMLEscaping.text($0))</li>"
        }.joined(separator: "\n")
        return [
            "<div>",
            "<h4>Storage</h4>",
            #"<dl class="data-list">"#,
            categories.isEmpty ? definitionItem("Categories", value: "None") : categories,
            definitionItem("Safe", value: bytes(attribution.safeBytes)),
            definitionItem("Review", value: bytes(attribution.reviewBytes)),
            definitionItem("Keep", value: bytes(attribution.keepBytes)),
            definitionItem("Unknown", value: bytes(attribution.unknownBytes)),
            "</dl>",
            "<h4>Matched rules</h4>",
            #"<ul class="rule-list">\#(rules.isEmpty ? "<li>None</li>" : rules)</ul>"#,
            "</div>",
        ].joined(separator: "\n")
    }

    private func applicationExplanations(
        _ explanations: [RecommendationExplanation]
    ) -> String {
        guard !explanations.isEmpty else {
            return emptyState("No rule explanation is available for this application.")
        }
        return
            #"<div class="explanation-list">\#(explanations.map(explanation).joined(separator: "\n"))</div>"#
    }

    private func explanation(_ explanation: RecommendationExplanation) -> String {
        let recommendation = RecommendationFormatter().title(for: explanation.recommendation)
        let risk = RiskFormatter().title(for: explanation.risk)
        let confidence = ConfidenceFormatter().title(for: explanation.confidence)
        let title =
            explanation.displayName ?? explanation.matchedRuleIdentifier ?? "Matched storage"
        return [
            #"<article class="explanation">"#,
            "<h4>\(HTMLEscaping.text(title))</h4>",
            #"<div class="explanation-meta">"#,
            #"<span class="pill \#(recommendationTone(explanation.recommendation))">\#(HTMLEscaping.text(recommendation))</span>"#,
            #"<span class="pill">Risk: \#(HTMLEscaping.text(risk))</span>"#,
            #"<span class="pill">Confidence: \#(HTMLEscaping.text(confidence))</span>"#,
            "</div>",
            "<p><strong>Reason:</strong> \(HTMLEscaping.text(explanation.reason))</p>",
            "<p><strong>Why:</strong> \(HTMLEscaping.text(explanation.rationale))</p>",
            #"<p class="secondary">Matched path: \#(HTMLEscaping.text(explanation.matchedPath))</p>"#,
            #"<p class="secondary">Estimated recovery: \#(bytes(explanation.estimatedRecoveryBytes ?? 0))</p>"#,
            "</article>",
        ].joined(separator: "\n")
    }
}

private extension HTMLReportSections {
    private func largestRecoverableItems() -> String {
        let items = document.largestRecoverableItems
        let body =
            items.isEmpty
            ? emptyState("No recoverable items were identified.")
            : #"<div class="recommendation-list">\#(items.map(recoverableItem).joined(separator: "\n"))</div>"#
        return section(
            identifier: "recoverable-items",
            title: "Largest Recoverable Items",
            note: "Existing recovery estimates ordered by size, then path.",
            body: body
        )
    }

    private func recoverableItem(_ explanation: RecommendationExplanation) -> String {
        let title =
            explanation.displayName ?? explanation.matchedRuleIdentifier
            ?? pathName(explanation.matchedPath)
        let recommendation = RecommendationFormatter().title(for: explanation.recommendation)
        let risk = RiskFormatter().title(for: explanation.risk)
        let search = HTMLEscaping.searchValue([
            title,
            explanation.application ?? "",
            recommendation,
            explanation.matchedRuleIdentifier ?? "",
        ])
        return [
            #"<article class="recommendation-row" data-searchable="\#(search)">"#,
            "<div><h3>\(HTMLEscaping.text(title))</h3>",
            #"<p class="secondary">\#(HTMLEscaping.text(explanation.matchedPath))</p></div>"#,
            summaryValue("Recovery", value: bytes(explanation.estimatedRecoveryBytes ?? 0)),
            summaryValue("Recommendation", value: recommendation),
            summaryValue("Risk", value: risk),
            summaryValue("Application", value: explanation.application ?? "Unknown"),
            "</article>",
        ].joined(separator: "\n")
    }

    private func ruleAnalytics() -> String {
        let analytics = document.analytics
        let sources = document.ruleSources
        let values = [
            ("Applications", count(analytics.detectedApplications.count)),
            ("Matched rules", count(analytics.rules.matchedRuleCount)),
            ("Rule matches", count(analytics.rules.totalMatchCount)),
            ("Built-in rules", count(sources.builtInRules)),
            ("Rule packs", count(sources.rulePacks)),
            ("Pack rules", count(sources.packRules)),
            ("Custom rules", count(sources.customRules)),
            ("Overrides", count(sources.overrides)),
            ("Disabled", count(sources.disabled)),
            ("Unknown nodes", count(analytics.coverage.unknownNodes)),
            ("Coverage", percent(analytics.coverage.percentage)),
        ]
        let frequencies = ruleFrequencyList(analytics.rules.mostCommonRules)
        return section(
            identifier: "rule-analytics",
            title: "Rule Analytics",
            body: definitionGrid(values, cssClass: "rule-grid") + frequencies
        )
    }

    private func ruleFrequencyList(_ rules: [RuleMatchStatistics]) -> String {
        guard !rules.isEmpty else {
            return emptyState("No rule matches were recorded.")
        }
        let rows = rules.map { rule in
            let search = HTMLEscaping.searchValue([rule.ruleIdentifier, "rule"])
            let label = rule.matchCount == 1 ? "match" : "matches"
            return
                #"<div data-searchable="\#(search)"><dt>\#(HTMLEscaping.text(rule.ruleIdentifier))</dt><dd>\#(count(rule.matchCount)) \#(label)</dd></div>"#
        }.joined(separator: "\n")
        return #"<div><h3>Most common rule matches</h3><dl class="data-list">\#(rows)</dl></div>"#
    }

    private func storageAttribution() -> String {
        let applications = document.attribution.applications
        let chart = chartPanel(
            "Top applications by storage",
            chart: HTMLCharts().applicationBars(applications)
        )
        let rows = applications.prefix(10).map { application in
            definitionItem(
                application.name,
                value:
                    "\(bytes(application.totalBytes)) total, \(bytes(application.recoverableBytes)) recoverable"
            )
        }.joined(separator: "\n")
        let list =
            rows.isEmpty
            ? emptyState("No application attribution is available.")
            : #"<dl class="data-list">\#(rows)</dl>"#
        return section(
            identifier: "storage-attribution",
            title: "Storage Attribution",
            note:
                "Top applications use authoritative rule metadata and nonoverlapping logical bytes.",
            body: chart + list
        )
    }

    private func warnings() -> String {
        let body: String
        if document.warnings.isEmpty {
            body = emptyState("No protected descendants were skipped.")
        } else {
            body =
                #"<ul class="warning-list">\#(document.warnings.map(warning).joined(separator: "\n"))</ul>"#
        }
        return section(
            identifier: "warnings",
            title: "Warnings",
            note: "Permission diagnostics copied from the completed scan.",
            body: body
        )
    }

    private func warning(_ warning: ScannerDiagnostic) -> String {
        let codes = [
            warning.cocoaErrorCode.map { "Cocoa \($0)" },
            warning.posixErrorCode.map { "POSIX \($0)" },
        ].compactMap { $0 }.joined(separator: ", ")
        let metadata = codes.isEmpty ? warning.api.rawValue : "\(warning.api.rawValue), \(codes)"
        return [
            #"<li class="warning-item">"#,
            "<strong>\(HTMLEscaping.text(warning.path))</strong>",
            "<span>\(HTMLEscaping.text(warning.reason))</span>",
            "<span>\(HTMLEscaping.text(metadata))</span>",
            "</li>",
        ].joined(separator: "\n")
    }
}

private extension HTMLReportSections {
    private func section(
        identifier: String,
        title: String,
        note: String? = nil,
        body: String
    ) -> String {
        let noteMarkup =
            note.map {
                #"<p class="section-note">\#(HTMLEscaping.text($0))</p>"#
            } ?? ""
        return [
            #"<section class="report-section" id="\#(HTMLEscaping.text(identifier))" aria-labelledby="\#(HTMLEscaping.text(identifier))-title">"#,
            #"<div class="section-heading"><h2 id="\#(HTMLEscaping.text(identifier))-title">\#(HTMLEscaping.text(title))</h2>\#(noteMarkup)</div>"#,
            body,
            "</section>",
        ].joined(separator: "\n")
    }

    private func definitionGrid(
        _ values: [(String, String)],
        cssClass: String
    ) -> String {
        let items = values.map {
            definitionItem($0.0, value: $0.1)
        }.joined(separator: "\n")
        return #"<dl class="\#(cssClass)">\#(items)</dl>"#
    }

    private func definitionItem(_ label: String, value: String) -> String {
        "<div><dt>\(HTMLEscaping.text(label))</dt><dd>\(HTMLEscaping.text(value))</dd></div>"
    }

    private func summaryValue(_ label: String, value: String) -> String {
        #"<span class="summary-value"><span>\#(HTMLEscaping.text(label))</span><strong>\#(HTMLEscaping.text(value))</strong></span>"#
    }

    private func metricCard(_ label: String, _ value: String, tone: String) -> String {
        #"<article class="storage-metric tone-\#(tone)"><p>\#(HTMLEscaping.text(label))</p><strong>\#(HTMLEscaping.text(value))</strong></article>"#
    }

    private func chartPanel(_ title: String, chart: String) -> String {
        #"<div class="chart-panel"><h3>\#(HTMLEscaping.text(title))</h3>\#(chart)</div>"#
    }

    private func emptyState(_ message: String) -> String {
        #"<p class="empty-state">\#(HTMLEscaping.text(message))</p>"#
    }

    private func recommendationTone(
        _ recommendation: IntelligenceRecommendation.Kind?
    ) -> String {
        switch recommendation {
        case .safeToClean:
            "safe"
        case .review, .requiresManualVerification:
            "review"
        case .keep, .systemManaged, nil:
            "keep"
        }
    }

    private func pathName(_ path: String) -> String {
        path.split(separator: "/").last.map(String.init) ?? path
    }

    private func bytes(_ value: UInt64) -> String {
        CLIValueFormatter.bytes(value)
    }

    private func count<T: BinaryInteger>(_ value: T) -> String {
        CLIValueFormatter.count(UInt64(clamping: value))
    }

    private func percent(_ value: Double) -> String {
        CLIValueFormatter.percent(value)
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.string(from: date)
    }
}
// swiftlint:enable line_length
