import StorageCore

struct PackFormatter: Sendable {
    func render(_ output: PackCommandOutput, verbose: Bool) -> String {
        guard output.installedPacks > 0 || !output.diagnostics.isEmpty else {
            return TerminalLayout.document(
                title: "Rule Packs",
                lead: "ℹ No Rule Packs installed.",
                sections: [
                    TerminalLayout.section(
                        "Directory",
                        lines: [output.packsDirectory]
                    )
                ]
            )
        }

        var sections = [summarySection(output)]
        sections.append(contentsOf: output.packs.map { packSection($0, verbose: verbose) })
        if !output.diagnostics.isEmpty {
            sections.append(
                TerminalLayout.section(
                    "Discovery Warnings",
                    lines: output.diagnostics.map(diagnosticLine)
                )
            )
        }
        return TerminalLayout.document(
            title: "Rule Packs",
            lead: hasErrors(output)
                ? "⚠ Compatible packs loaded; some packs were rejected"
                : "✓ Installed Rule Packs ready",
            sections: sections
        )
    }

    private func summarySection(_ output: PackCommandOutput) -> [String] {
        TerminalLayout.section(
            "Registry",
            rows: [
                ("Installed packs", CLIValueFormatter.count(output.installedPacks)),
                ("Compatible packs", CLIValueFormatter.count(output.compatiblePacks)),
                ("Pack rules", CLIValueFormatter.count(output.packRules)),
            ]
        )
    }

    private func packSection(_ pack: InstalledPackOutput, verbose: Bool) -> [String] {
        var rows: [(String, String)] = [
            ("Identifier", pack.id ?? "Unavailable"),
            ("Version", pack.version ?? "Unavailable"),
            ("Rules", CLIValueFormatter.count(pack.rules)),
            ("Status", statusTitle(pack.status)),
        ]
        if pack.status == .incompatible {
            rows.append(("Requires", "Owly \(pack.minimumOwlyVersion ?? "Unknown")"))
        }
        if verbose {
            rows.append(contentsOf: [
                ("Author", pack.author ?? "Unavailable"),
                ("License", pack.license ?? "Unavailable"),
                ("Homepage", pack.homepage ?? "Unavailable"),
            ])
        }

        var lines = TerminalLayout.section(pack.name ?? pack.directory, rows: rows)
        if verbose, let description = pack.description {
            lines.append("  Description")
            lines.append("    \(description)")
        }
        if !pack.diagnostics.isEmpty {
            lines.append("  Diagnostics")
            lines.append(contentsOf: pack.diagnostics.map { "    \(diagnosticLine($0))" })
        }
        return lines
    }

    private func statusTitle(_ status: PackRuntimeStatus) -> String {
        switch status {
        case .compatible:
            "Compatible"
        case .incompatible:
            "Incompatible"
        case .invalid:
            "Invalid"
        }
    }

    private func diagnosticLine(_ diagnostic: PackDiagnosticOutput) -> String {
        let location = diagnostic.line.map { ":\($0)" } ?? ""
        return "\(diagnostic.file)\(location): \(diagnostic.message)"
    }

    private func hasErrors(_ output: PackCommandOutput) -> Bool {
        output.diagnostics.contains { $0.severity == .error }
            || output.packs.contains { $0.status != .compatible }
    }
}
