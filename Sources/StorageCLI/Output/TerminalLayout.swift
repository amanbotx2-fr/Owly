import Foundation

/// Shared plain-text layout helpers used by every human-facing command formatter.
enum TerminalLayout {
    static func document(
        title: String,
        lead: String? = nil,
        sections: [[String]]
    ) -> String {
        var lines = ["Owly \(title)"]

        if let lead {
            lines.append(lead)
        }

        for section in sections where !section.isEmpty {
            lines.append("")
            lines.append(contentsOf: section)
        }

        return lines.joined(separator: "\n")
    }

    static func section(
        _ title: String,
        rows: [(String, String)]
    ) -> [String] {
        [title] + alignedRows(rows)
    }

    static func section(
        _ title: String,
        lines: [String]
    ) -> [String] {
        [title] + lines.map { "  \($0)" }
    }

    static func alignedRows(_ rows: [(String, String)]) -> [String] {
        let width = rows.map(\.0.count).max() ?? 0
        return rows.map { label, value in
            "  \(label.padding(toLength: width, withPad: " ", startingAt: 0))  \(value)"
        }
    }

    static func bullet(_ text: String) -> String {
        "• \(text)"
    }
}
