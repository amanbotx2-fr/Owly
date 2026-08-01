import Foundation

/// Validates Rule Pack manifest metadata and Owly-version compatibility.
public struct PackValidator: Sendable {
    private let compatibility = PackCompatibility()

    /// Creates the production pack manifest validator.
    public init() {}

    /// Returns ordered diagnostics for one decoded manifest.
    public func validate(
        _ manifest: PackManifest,
        file: String,
        currentOwlyVersion: String
    ) -> [CustomRuleDiagnostic] {
        schemaDiagnostics(manifest, file: file)
            + requiredFieldDiagnostics(manifest, file: file)
            + versionDiagnostics(
                manifest,
                file: file,
                currentOwlyVersion: currentOwlyVersion
            )
            + homepageDiagnostics(manifest, file: file)
            + unknownFieldDiagnostics(manifest, file: file)
    }

    private func schemaDiagnostics(
        _ manifest: PackManifest,
        file: String
    ) -> [CustomRuleDiagnostic] {
        guard manifest.schemaVersion != PackManifest.supportedSchemaVersion else {
            return []
        }
        return [
            diagnostic(
                .unsupportedPackSchemaVersion,
                file: file,
                manifest: manifest,
                reason:
                    "Rule Pack manifest schema version \(manifest.schemaVersion) is not supported."
            )
        ]
    }

    private func requiredFieldDiagnostics(
        _ manifest: PackManifest,
        file: String
    ) -> [CustomRuleDiagnostic] {
        requiredTextFields(manifest).compactMap { field, value in
            guard value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return nil
            }
            return diagnostic(
                .invalidPackManifest,
                file: file,
                manifest: manifest,
                reason: "Rule Pack manifest field '\(field)' must not be empty."
            )
        }
    }

    private func versionDiagnostics(
        _ manifest: PackManifest,
        file: String,
        currentOwlyVersion: String
    ) -> [CustomRuleDiagnostic] {
        var diagnostics: [CustomRuleDiagnostic] = []
        if !compatibility.isValidSemanticVersion(manifest.version) {
            diagnostics.append(
                diagnostic(
                    .invalidPackManifest,
                    file: file,
                    manifest: manifest,
                    reason:
                        "Rule Pack version '\(manifest.version)' is not valid semantic versioning."
                )
            )
        }
        guard compatibility.isValidSemanticVersion(manifest.minimumOwlyVersion) else {
            diagnostics.append(
                diagnostic(
                    .invalidPackManifest,
                    file: file,
                    manifest: manifest,
                    reason:
                        "Minimum Owly version '\(manifest.minimumOwlyVersion)' is not valid semantic versioning."
                )
            )
            return diagnostics
        }
        if compatibility.status(
            minimumOwlyVersion: manifest.minimumOwlyVersion,
            currentOwlyVersion: currentOwlyVersion
        ) == .incompatible {
            diagnostics.append(
                diagnostic(
                    .incompatiblePackVersion,
                    file: file,
                    manifest: manifest,
                    reason:
                        "Rule Pack requires Owly \(manifest.minimumOwlyVersion); "
                        + "the current version is \(currentOwlyVersion)."
                )
            )
        }
        return diagnostics
    }

    private func homepageDiagnostics(
        _ manifest: PackManifest,
        file: String
    ) -> [CustomRuleDiagnostic] {
        guard !isValidHomepage(manifest.homepage) else {
            return []
        }
        return [
            diagnostic(
                .invalidPackManifest,
                file: file,
                manifest: manifest,
                reason: "Rule Pack homepage must be an absolute HTTP or HTTPS URL."
            )
        ]
    }

    private func unknownFieldDiagnostics(
        _ manifest: PackManifest,
        file: String
    ) -> [CustomRuleDiagnostic] {
        manifest.unknownFields.map { field in
            diagnostic(
                .unsupportedManifestField,
                severity: .warning,
                file: file,
                manifest: manifest,
                reason: "Unknown manifest field '\(field)' was ignored."
            )
        }
    }

    private func requiredTextFields(_ manifest: PackManifest) -> [(String, String)] {
        [
            ("id", manifest.id),
            ("name", manifest.name),
            ("version", manifest.version),
            ("description", manifest.description),
            ("author", manifest.author),
            ("license", manifest.license),
            ("homepage", manifest.homepage),
            ("minimumOwlyVersion", manifest.minimumOwlyVersion),
        ]
    }

    private func isValidHomepage(_ value: String) -> Bool {
        guard
            let components = URLComponents(string: value),
            ["http", "https"].contains(components.scheme?.lowercased() ?? ""),
            components.host?.isEmpty == false
        else {
            return false
        }
        return true
    }

    private func diagnostic(
        _ code: CustomRuleDiagnosticCode,
        severity: CustomRuleDiagnosticSeverity = .error,
        file: String,
        manifest: PackManifest,
        reason: String
    ) -> CustomRuleDiagnostic {
        CustomRuleDiagnostic(
            code: code,
            severity: severity,
            file: file,
            ruleIdentifier: manifest.id,
            reason: reason
        )
    }
}
