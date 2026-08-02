import Foundation

/// One immutable startup snapshot shared by every command in a process.
struct ConfigurationState: Equatable, Sendable {
    let configuration: OwlyConfiguration
    let document: ConfigurationDocument
    let fileURL: URL
    let fileExists: Bool
    let diagnostics: [ConfigurationDiagnostic]
    let loadedFileCount: Int

    var errors: [ConfigurationDiagnostic] {
        diagnostics.filter { $0.severity == .error }
    }

    var warnings: [ConfigurationDiagnostic] {
        diagnostics.filter { $0.severity == .warning }
    }

    var isValid: Bool {
        errors.isEmpty
    }
}
