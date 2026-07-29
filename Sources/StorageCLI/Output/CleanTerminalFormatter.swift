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
        var lines = [
            "Owly Clean",
            "Mode: \(modeTitle(output.mode))",
            "Root: \(output.path)",
            "Recommendation: Safe to clean",
            "Planned items: \(output.plan.itemCount)",
            "Estimated recovery: \(CLIValueFormatter.bytes(output.plan.estimatedRecoverableBytes))",
        ]

        switch output.mode {
        case .dryRun:
            appendDryRun(output, to: &lines)
        case .apply:
            appendExecution(output.execution, to: &lines)
        }
        return lines.joined(separator: "\n")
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
        var lines = [normalOutput(output)]
        guard !output.plan.items.isEmpty else {
            return lines[0]
        }

        lines.append("Plan details:")
        for (index, item) in output.plan.items.enumerated() {
            lines.append("\(index + 1). \(item.path)")
            lines.append("   Reason: \(item.reason)")
            lines.append("   Risk: \(item.risk.rawValue.capitalized)")
            lines.append(
                "   Estimated bytes: \(item.estimatedRecoverableBytes)"
            )
        }
        return lines.joined(separator: "\n")
    }

    private func appendDryRun(
        _ output: CleanCommandOutput,
        to lines: inout [String]
    ) {
        guard !output.plan.items.isEmpty else {
            lines.append("No safe cleanup items were found.")
            lines.append("No items were deleted.")
            return
        }

        lines.append("Planned deletions:")
        for item in output.plan.items {
            lines.append(
                "- \(item.path) (\(CLIValueFormatter.bytes(item.estimatedRecoverableBytes)))"
            )
        }
        lines.append("Dry run only. No items were deleted.")
    }

    private func appendExecution(
        _ execution: CleanExecutionOutput?,
        to lines: inout [String]
    ) {
        guard let execution else {
            return
        }
        lines.append("Deleted: \(execution.deletedCount)")
        appendDeleted(execution.deletedItems, to: &lines)
        lines.append("Skipped: \(execution.skippedCount)")
        appendSkipped(execution.skippedItems, to: &lines)
        lines.append("Failed: \(execution.failedCount)")
        appendFailed(execution.failedItems, to: &lines)
        lines.append(
            "Recovered: \(CLIValueFormatter.bytes(execution.recoveredBytes))"
        )
    }

    private func appendDeleted(
        _ items: [CleanDeletedItemOutput],
        to lines: inout [String]
    ) {
        for item in items {
            lines.append(
                "- \(item.path) (\(CLIValueFormatter.bytes(item.recoveredBytes)))"
            )
        }
    }

    private func appendSkipped(
        _ items: [CleanSkippedItemOutput],
        to lines: inout [String]
    ) {
        for item in items {
            lines.append("- \(item.path) (\(skipReason(item.reason)))")
        }
    }

    private func appendFailed(
        _ items: [CleanFailedItemOutput],
        to lines: inout [String]
    ) {
        for item in items {
            lines.append("- \(item.path) (Deletion failed)")
        }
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
