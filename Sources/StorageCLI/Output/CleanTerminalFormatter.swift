/// Renders deterministic cleanup plans and execution results for terminal users.
struct CleanTerminalFormatter: Sendable {
    func render(
        _ output: CleanCommandOutput,
        verbosity: Verbosity
    ) -> String {
        switch verbosity {
        case .quiet:
            quietOutput(output)
        case .normal:
            normalOutput(output)
        case .verbose:
            verboseOutput(output)
        }
    }

    private func normalOutput(_ output: CleanCommandOutput) -> String {
        var sections = [
            TerminalLayout.section(
                "Overview",
                rows: [
                    ("Mode", modeTitle(output.mode)),
                    ("Root", output.path),
                    ("Recommendation", "Safe to clean"),
                ]
            ),
            TerminalLayout.section(
                "Plan",
                rows: [
                    (
                        "Planned items",
                        CLIValueFormatter.count(output.plan.itemCount)
                    ),
                    (
                        "Estimated recovery",
                        CLIValueFormatter.bytes(output.plan.estimatedRecoverableBytes)
                    ),
                ]
            ),
        ]

        switch output.mode {
        case .dryRun:
            sections.append(dryRunSection(output))
        case .apply:
            sections.append(executionSection(output.execution))
        }
        return TerminalLayout.document(
            title: "Clean",
            lead: lead(output),
            sections: sections
        )
    }

    private func quietOutput(_ output: CleanCommandOutput) -> String {
        guard let execution = output.execution else {
            return
                "mode=dry-run root=\(output.path) planned=\(output.plan.itemCount) "
                + "recoverableBytes=\(output.plan.estimatedRecoverableBytes)"
        }
        return
            "mode=apply root=\(output.path) deleted=\(execution.deletedCount) "
            + "skipped=\(execution.skippedCount) failed=\(execution.failedCount) "
            + "recoveredBytes=\(execution.recoveredBytes)"
    }

    private func verboseOutput(_ output: CleanCommandOutput) -> String {
        guard !output.plan.items.isEmpty else {
            return normalOutput(output)
        }

        var lines: [String] = []
        for (index, item) in output.plan.items.enumerated() {
            lines.append("\(index + 1). \(item.path)")
            lines.append("   Reason           \(item.reason)")
            lines.append("   Risk             \(item.risk.rawValue.capitalized)")
            lines.append(
                "   Estimated bytes  \(item.estimatedRecoverableBytes)"
            )
        }
        return [
            normalOutput(output),
            TerminalLayout.section(
                "Details",
                lines: lines
            ).joined(separator: "\n"),
        ].joined(separator: "\n\n")
    }

    private func dryRunSection(_ output: CleanCommandOutput) -> [String] {
        guard !output.plan.items.isEmpty else {
            return TerminalLayout.section(
                "Execution",
                lines: [
                    "ℹ No safe cleanup items were found.",
                    "Dry run only. No items were deleted.",
                ]
            )
        }

        var lines = output.plan.items.map {
            TerminalLayout.bullet(
                "\($0.path) (\(CLIValueFormatter.bytes($0.estimatedRecoverableBytes)))"
            )
        }
        lines.append("ℹ Dry run only. No items were deleted.")
        return TerminalLayout.section(
            "Execution",
            lines: lines
        )
    }

    private func executionSection(
        _ execution: CleanExecutionOutput?
    ) -> [String] {
        guard let execution else {
            return []
        }

        var lines = TerminalLayout.alignedRows([
            ("Deleted", CLIValueFormatter.count(execution.deletedCount)),
            ("Skipped", CLIValueFormatter.count(execution.skippedCount)),
            ("Failed", CLIValueFormatter.count(execution.failedCount)),
            (
                "Recovered",
                CLIValueFormatter.bytes(execution.recoveredBytes)
            ),
        ])
        appendDeleted(execution.deletedItems, to: &lines)
        appendSkipped(execution.skippedItems, to: &lines)
        appendFailed(execution.failedItems, to: &lines)
        return ["Execution"] + lines
    }

    private func lead(_ output: CleanCommandOutput) -> String {
        guard let execution = output.execution else {
            return output.plan.itemCount == 0
                ? "ℹ Nothing safe to clean"
                : "ℹ Dry run — no files will be removed"
        }
        if execution.failedCount > 0 {
            return "⚠ Cleanup completed with failures"
        }
        return "✓ Cleanup completed"
    }

    private func appendDeleted(
        _ items: [CleanDeletedItemOutput],
        to lines: inout [String]
    ) {
        lines.append(
            contentsOf: items.map {
                "✓ \($0.path) (\(CLIValueFormatter.bytes($0.recoveredBytes)))"
            }
        )
    }

    private func appendSkipped(
        _ items: [CleanSkippedItemOutput],
        to lines: inout [String]
    ) {
        for item in items {
            lines.append("⚠ \(item.path) (\(skipReason(item.reason)))")
        }
    }

    private func appendFailed(
        _ items: [CleanFailedItemOutput],
        to lines: inout [String]
    ) {
        lines.append(
            contentsOf: items.map {
                "✖ \($0.path) (Deletion failed; item was left unchanged)"
            }
        )
    }

    private func modeTitle(_ mode: CleanMode) -> String {
        switch mode {
        case .dryRun:
            "Dry run"
        case .apply:
            "Apply"
        }
    }

    private func skipReason(_ reason: CleanSkipReason) -> String {
        switch reason {
        case .noLongerExists:
            "No longer exists"
        case .noLongerQualifies:
            "No longer qualifies"
        }
    }
}
