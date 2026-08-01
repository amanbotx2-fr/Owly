import Foundation
import StorageCore

// swiftlint:disable line_length

/// Generates accessible inline SVG charts from already-aggregated report values.
struct HTMLCharts: Sendable {
    func applicationBars(
        _ applications: [ApplicationAttribution],
        limit: Int = 10
    ) -> String {
        let values = Array(applications.prefix(max(0, limit)))
        guard !values.isEmpty else {
            return emptyChart(title: "Application storage", message: "No application storage")
        }

        let rowHeight = 34
        let height = max(52, values.count * rowHeight + 18)
        let largest = values.map(\.totalBytes).max() ?? 0
        let description = values.map {
            "\($0.name) \(CLIValueFormatter.bytes($0.totalBytes))"
        }.joined(separator: ", ")
        var lines = chartHeader(
            title: "Largest applications by storage",
            description: description,
            viewBox: "0 0 720 \(height)"
        )

        for (index, application) in values.enumerated() {
            let yPosition = index * rowHeight + 10
            let width = barWidth(application.totalBytes, maximum: largest)
            lines.append(
                #"<text x="0" y="\#(yPosition + 16)">\#(HTMLEscaping.text(application.name))</text>"#
            )
            lines.append(
                #"<rect class="track" x="210" y="\#(yPosition)" width="340" height="20" rx="5" />"#)
            lines.append(
                #"<rect class="bar" x="210" y="\#(yPosition)" width="\#(number(width))" height="20" rx="5" />"#
            )
            lines.append(
                #"<text x="565" y="\#(yPosition + 16)">\#(HTMLEscaping.text(CLIValueFormatter.bytes(application.totalBytes)))</text>"#
            )
        }

        lines.append("</svg>")
        return lines.joined(separator: "\n")
    }

    func recommendationDonut(
        _ recommendations: RecommendationStatistics
    ) -> String {
        let segments = recommendationSegments(recommendations)
        let total = segments.reduce(into: UInt64(0)) {
            $0 = addingWithoutOverflow($0, $1.bytes)
        }
        let description = segments.map {
            "\($0.label) \(CLIValueFormatter.bytes($0.bytes))"
        }.joined(separator: ", ")
        var lines = chartHeader(
            title: "Storage recommendation distribution",
            description: description,
            viewBox: "0 0 240 240"
        )
        lines.append(
            #"<circle class="track" cx="120" cy="120" r="78" style="fill: none; stroke: var(--line);" stroke-width="22" />"#
        )

        var offset = 0.0
        for segment in segments where segment.bytes > 0 && total > 0 {
            let percentage = Double(segment.bytes) / Double(total) * 100
            lines.append(
                #"<circle class="\#(segment.cssClass)" cx="120" cy="120" r="78" pathLength="100" style="fill: none;" stroke-width="22" stroke-dasharray="\#(number(percentage)) \#(number(100 - percentage))" stroke-dashoffset="-\#(number(offset))" transform="rotate(-90 120 120)" />"#
            )
            offset += percentage
        }

        lines.append(#"<text x="120" y="116" text-anchor="middle">Analyzed</text>"#)
        lines.append(
            #"<text x="120" y="140" text-anchor="middle" class="chart-total">\#(HTMLEscaping.text(CLIValueFormatter.bytes(total)))</text>"#
        )
        lines.append("</svg>")
        return lines.joined(separator: "\n")
    }

    func storageStack(
        _ recommendations: RecommendationStatistics
    ) -> String {
        let segments = recommendationSegments(recommendations)
        let total = segments.reduce(into: UInt64(0)) {
            $0 = addingWithoutOverflow($0, $1.bytes)
        }
        let description = segments.map {
            "\($0.label) \(CLIValueFormatter.bytes($0.bytes))"
        }.joined(separator: ", ")
        var lines = chartHeader(
            title: "Stacked storage classification",
            description: description,
            viewBox: "0 0 720 50"
        )
        lines.append(#"<rect class="track" x="0" y="12" width="720" height="26" rx="7" />"#)

        var xPosition = 0.0
        for segment in segments where segment.bytes > 0 && total > 0 {
            let width = Double(segment.bytes) / Double(total) * 720
            lines.append(
                #"<rect class="\#(segment.cssClass)" x="\#(number(xPosition))" y="12" width="\#(number(width))" height="26" />"#
            )
            xPosition += width
        }

        lines.append("</svg>")
        return lines.joined(separator: "\n")
    }

    private func chartHeader(
        title: String,
        description: String,
        viewBox: String
    ) -> [String] {
        [
            #"<svg class="chart" viewBox="\#(viewBox)" role="img" aria-label="\#(HTMLEscaping.text(title))">"#,
            "<title>\(HTMLEscaping.text(title))</title>",
            "<desc>\(HTMLEscaping.text(description))</desc>",
        ]
    }

    private func emptyChart(title: String, message: String) -> String {
        [
            #"<svg class="chart" viewBox="0 0 720 60" role="img" aria-label="\#(HTMLEscaping.text(title))">"#,
            "<title>\(HTMLEscaping.text(title))</title>",
            "<desc>\(HTMLEscaping.text(message))</desc>",
            #"<text x="0" y="32">\#(HTMLEscaping.text(message))</text>"#,
            "</svg>",
        ].joined(separator: "\n")
    }

    private func recommendationSegments(
        _ recommendations: RecommendationStatistics
    ) -> [HTMLChartSegment] {
        [
            HTMLChartSegment(label: "Safe", bytes: recommendations.safeBytes, cssClass: "safe"),
            HTMLChartSegment(
                label: "Review", bytes: recommendations.reviewBytes, cssClass: "review"),
            HTMLChartSegment(label: "Keep", bytes: recommendations.keepBytes, cssClass: "keep"),
            HTMLChartSegment(
                label: "Unknown", bytes: recommendations.unknownBytes, cssClass: "unknown"),
        ]
    }

    private func barWidth(_ value: UInt64, maximum: UInt64) -> Double {
        guard value > 0, maximum > 0 else {
            return 0
        }
        return max(2, Double(value) / Double(maximum) * 340)
    }

    private func number(_ value: Double) -> String {
        String(format: "%.3f", locale: Locale(identifier: "en_US_POSIX"), value)
    }

    private func addingWithoutOverflow(_ first: UInt64, _ second: UInt64) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}

private struct HTMLChartSegment {
    let label: String
    let bytes: UInt64
    let cssClass: String
}
// swiftlint:enable line_length
