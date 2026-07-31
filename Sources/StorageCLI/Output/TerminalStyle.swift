import Darwin
import Foundation

/// Whether a terminal stream can display interactive styling.
struct TerminalCapabilities: Equatable, Sendable {
    let standardOutputIsTerminal: Bool
    let standardErrorIsTerminal: Bool

    static var current: TerminalCapabilities {
        TerminalCapabilities(
            standardOutputIsTerminal: isatty(STDOUT_FILENO) != 0,
            standardErrorIsTerminal: isatty(STDERR_FILENO) != 0
        )
    }
}

/// Lightweight semantic ANSI styling for human-facing terminal output.
struct TerminalStyler: Sendable {
    private enum Code: String {
        case reset = "\u{001B}[0m"
        case boldBlue = "\u{001B}[1;34m"
        case blue = "\u{001B}[34m"
        case green = "\u{001B}[32m"
        case yellow = "\u{001B}[33m"
        case red = "\u{001B}[31m"
        case boldRed = "\u{001B}[1;31m"
        case gray = "\u{001B}[90m"
    }

    private static let sectionHeadings: Set<String> = [
        "Analysis",
        "Applications Detected",
        "Classification",
        "Details",
        "Diagnostics",
        "Execution",
        "Health",
        "Matched Rule",
        "Nodes",
        "Overview",
        "Permission Diagnostics",
        "Plan",
        "Reason",
        "Recognition",
        "Recommendation Summary",
        "Recommendation Explanations",
        "Recommendations",
        "Results",
        "Risk",
        "Rule Metadata",
        "Skipped Directories",
        "Storage",
        "Suggestions:",
        "Top Applications by Storage",
        "Most Common Rule Matches",
        "Warnings",
        "Why",
    ]

    let isEnabled: Bool

    func render(_ text: String) -> String {
        guard isEnabled else {
            return text
        }

        return
            text
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { style(String($0)) }
            .joined(separator: "\n")
    }

    private func style(_ line: String) -> String {
        let trimmed = line.trimmingCharacters(in: .whitespaces)

        if trimmed.hasPrefix("Owly ") {
            return wrap(line, in: .boldBlue)
        }
        if trimmed.hasPrefix("Error:") {
            return wrap(line, in: .boldRed)
        }
        if trimmed.hasPrefix("✖") || containsCriticalFailure(trimmed) {
            return wrap(line, in: .red)
        }
        if trimmed.hasPrefix("⚠") || containsWarning(trimmed) {
            return wrap(line, in: .yellow)
        }
        if trimmed.hasPrefix("✓") || containsSafeOutcome(trimmed) {
            return wrap(line, in: .green)
        }
        if trimmed.hasPrefix("ℹ") {
            return wrap(line, in: .blue)
        }
        if Self.sectionHeadings.contains(trimmed) || isHelpHeading(trimmed) {
            return wrap(line, in: .boldBlue)
        }
        if isSecondaryLine(line, trimmed: trimmed) {
            return wrap(line, in: .gray)
        }
        return line
    }

    private func containsCriticalFailure(_ line: String) -> Bool {
        line.contains("Critical")
            || line.contains("Failed")
            || line.contains("Deletion failed")
    }

    private func containsWarning(_ line: String) -> Bool {
        line.contains("Needs Attention")
            || line.contains("Review")
            || line.contains("Skipped")
    }

    private func containsSafeOutcome(_ line: String) -> Bool {
        line.contains("Healthy")
            || line.contains("Safe to clean")
            || line.contains("Deleted")
    }

    private func isHelpHeading(_ line: String) -> Bool {
        [
            "ARGUMENTS:",
            "DESCRIPTION:",
            "EXAMPLES:",
            "EXIT CODES:",
            "OPTIONS:",
            "OUTPUT:",
            "OVERVIEW:",
            "USAGE:",
        ].contains(line)
    }

    private func isSecondaryLine(_ line: String, trimmed: String) -> Bool {
        trimmed.hasPrefix("Exit code:")
            || trimmed.hasPrefix("•")
            || line.hasPrefix("  ")
    }

    private func wrap(_ line: String, in code: Code) -> String {
        code.rawValue + line + Code.reset.rawValue
    }
}
