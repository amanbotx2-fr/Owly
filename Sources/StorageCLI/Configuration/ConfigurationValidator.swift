import Foundation

struct ConfigurationValidationResult: Equatable, Sendable {
    let configuration: OwlyConfiguration
    let diagnostics: [ConfigurationDiagnostic]
}

/// Validates one parsed document and resolves invalid or absent values to safe defaults.
struct ConfigurationValidator: Sendable {
    func validate(_ document: ConfigurationDocument) -> ConfigurationValidationResult {
        var diagnostics = unknownDiagnostics(in: document)
        let values = resolve(document, diagnostics: &diagnostics)

        return ConfigurationValidationResult(
            configuration: OwlyConfiguration(
                theme: values.theme,
                report: values.report,
                output: values.output,
                logging: values.logging,
                analytics: values.analytics,
                explain: values.explain,
                ruleSources: values.ruleSources
            ),
            diagnostics: ConfigurationDiagnostic.ordered(diagnostics)
        )
    }

    func scalar(for key: String, value: String) -> ConfigurationScalar? {
        guard ConfigurationDefaults.keyOrder.contains(key) else {
            return nil
        }
        switch key {
        case "report.html.open", "output.progress", "output.unicode", "output.timestamps",
            "analytics.enabled", "explain.verbose", "packs.enabled", "customRules.enabled",
            "validation.strict":
            return Self.parseBoolean(value).map(ConfigurationScalar.boolean)
        case "analytics.applicationLimit":
            return Int(value).map(ConfigurationScalar.integer)
        default:
            return .string(value.lowercased())
        }
    }

    static func parseBoolean(_ rawValue: String) -> Bool? {
        switch rawValue.lowercased() {
        case "true", "1", "yes", "on": true
        case "false", "0", "no", "off": false
        default: nil
        }
    }
}

private extension ConfigurationValidator {
    func resolve(
        _ document: ConfigurationDocument,
        diagnostics: inout [ConfigurationDiagnostic]
    ) -> ResolvedConfigurationValues {
        let defaults = ConfigurationDefaults.configuration
        let theme = enumValue(
            ConfigurationTheme.self,
            key: "theme",
            in: document,
            default: defaults.theme,
            diagnostics: &diagnostics
        )
        let logging = OwlyConfiguration.Logging(
            level: enumValue(
                LogLevel.self,
                key: "logging.level",
                in: document,
                default: defaults.logging.level,
                diagnostics: &diagnostics
            )
        )
        let explain = OwlyConfiguration.Explain(
            verbose: boolean(
                key: "explain.verbose",
                in: document,
                default: defaults.explain.verbose,
                diagnostics: &diagnostics
            )
        )
        return ResolvedConfigurationValues(
            theme: theme,
            report: resolveReport(document, theme: theme, diagnostics: &diagnostics),
            output: resolveOutput(document, diagnostics: &diagnostics),
            logging: logging,
            analytics: resolveAnalytics(document, diagnostics: &diagnostics),
            explain: explain,
            ruleSources: resolveRuleSources(document, diagnostics: &diagnostics)
        )
    }

    func resolveReport(
        _ document: ConfigurationDocument,
        theme: ConfigurationTheme,
        diagnostics: inout [ConfigurationDiagnostic]
    ) -> OwlyConfiguration.Report {
        let defaults = ConfigurationDefaults.configuration.report
        return OwlyConfiguration.Report(
            defaultFormat: enumValue(
                ConfigurationReportFormat.self,
                key: "report.default",
                in: document,
                default: defaults.defaultFormat,
                diagnostics: &diagnostics
            ),
            html: OwlyConfiguration.Report.HTML(
                theme: enumValue(
                    ConfigurationTheme.self,
                    key: "report.html.theme",
                    in: document,
                    default: document.values["theme"] == nil ? defaults.html.theme : theme,
                    diagnostics: &diagnostics
                ),
                open: boolean(
                    key: "report.html.open",
                    in: document,
                    default: defaults.html.open,
                    diagnostics: &diagnostics
                )
            )
        )
    }

    func resolveOutput(
        _ document: ConfigurationDocument,
        diagnostics: inout [ConfigurationDiagnostic]
    ) -> OwlyConfiguration.Output {
        let defaults = ConfigurationDefaults.configuration.output
        return OwlyConfiguration.Output(
            color: enumValue(
                ConfigurationColor.self,
                key: "output.color",
                in: document,
                default: defaults.color,
                diagnostics: &diagnostics
            ),
            progress: booleanValue("output.progress", defaults.progress, document, &diagnostics),
            unicode: booleanValue("output.unicode", defaults.unicode, document, &diagnostics),
            timestamps: booleanValue(
                "output.timestamps", defaults.timestamps, document, &diagnostics)
        )
    }

    func resolveAnalytics(
        _ document: ConfigurationDocument,
        diagnostics: inout [ConfigurationDiagnostic]
    ) -> OwlyConfiguration.Analytics {
        let defaults = ConfigurationDefaults.configuration.analytics
        return OwlyConfiguration.Analytics(
            enabled: booleanValue("analytics.enabled", defaults.enabled, document, &diagnostics),
            applicationLimit: integer(
                key: "analytics.applicationLimit",
                range: 1...1_000,
                in: document,
                default: defaults.applicationLimit,
                diagnostics: &diagnostics
            )
        )
    }

    func resolveRuleSources(
        _ document: ConfigurationDocument,
        diagnostics: inout [ConfigurationDiagnostic]
    ) -> OwlyConfiguration.RuleSources {
        let defaults = ConfigurationDefaults.configuration.ruleSources
        return OwlyConfiguration.RuleSources(
            packsEnabled: booleanValue(
                "packs.enabled", defaults.packsEnabled, document, &diagnostics),
            customRulesEnabled: booleanValue(
                "customRules.enabled", defaults.customRulesEnabled, document, &diagnostics
            ),
            strictValidation: booleanValue(
                "validation.strict", defaults.strictValidation, document, &diagnostics
            )
        )
    }

    func booleanValue(
        _ key: String,
        _ defaultValue: Bool,
        _ document: ConfigurationDocument,
        _ diagnostics: inout [ConfigurationDiagnostic]
    ) -> Bool {
        boolean(
            key: key,
            in: document,
            default: defaultValue,
            diagnostics: &diagnostics
        )
    }

    func unknownDiagnostics(in document: ConfigurationDocument) -> [ConfigurationDiagnostic] {
        var diagnostics: [ConfigurationDiagnostic] = []
        let unknownRoots = Set(
            document.declaredSections.compactMap { section -> String? in
                let root = section.split(separator: ".").first.map(String.init) ?? section
                return ConfigurationDefaults.sections.contains(root) ? nil : root
            })
        for section in unknownRoots.sorted() {
            diagnostics.append(
                diagnostic(
                    severity: .warning,
                    code: .unknownSection,
                    key: section,
                    in: document,
                    message: "Unknown configuration section '\(section)' was ignored."
                )
            )
        }
        let unknownKeys = document.values.keys.filter { key in
            let root = key.split(separator: ".").first.map(String.init) ?? key
            return !ConfigurationDefaults.keyOrder.contains(key) && !unknownRoots.contains(root)
        }
        for key in unknownKeys.sorted() {
            diagnostics.append(
                diagnostic(
                    severity: .warning,
                    code: .unknownKey,
                    key: key,
                    in: document,
                    message: "Unknown configuration key '\(key)' was ignored."
                )
            )
        }
        return diagnostics
    }

    func enumValue<Value: RawRepresentable>(
        _ type: Value.Type,
        key: String,
        in document: ConfigurationDocument,
        default defaultValue: Value,
        diagnostics: inout [ConfigurationDiagnostic]
    ) -> Value where Value.RawValue == String {
        guard let raw = document.values[key] else {
            return defaultValue
        }
        guard case .string(let value) = raw else {
            diagnostics.append(typeDiagnostic(key: key, expected: "a string", in: document))
            return defaultValue
        }
        guard let resolved = Value(rawValue: value.lowercased()) else {
            diagnostics.append(
                diagnostic(
                    severity: .error,
                    code: .invalidEnum,
                    key: key,
                    in: document,
                    message: "Configuration key '\(key)' has unsupported value '\(value)'."
                )
            )
            return defaultValue
        }
        return resolved
    }

    func boolean(
        key: String,
        in document: ConfigurationDocument,
        default defaultValue: Bool,
        diagnostics: inout [ConfigurationDiagnostic]
    ) -> Bool {
        guard let raw = document.values[key] else {
            return defaultValue
        }
        guard case .boolean(let value) = raw else {
            diagnostics.append(typeDiagnostic(key: key, expected: "true or false", in: document))
            return defaultValue
        }
        return value
    }

    func integer(
        key: String,
        range: ClosedRange<Int>,
        in document: ConfigurationDocument,
        default defaultValue: Int,
        diagnostics: inout [ConfigurationDiagnostic]
    ) -> Int {
        guard let raw = document.values[key] else {
            return defaultValue
        }
        guard case .integer(let value) = raw else {
            diagnostics.append(typeDiagnostic(key: key, expected: "an integer", in: document))
            return defaultValue
        }
        guard range.contains(value) else {
            diagnostics.append(
                diagnostic(
                    severity: .error,
                    code: .invalidValue,
                    key: key,
                    in: document,
                    message:
                        "Configuration key '\(key)' must be between \(range.lowerBound) and \(range.upperBound)."
                )
            )
            return defaultValue
        }
        return value
    }

    func typeDiagnostic(
        key: String,
        expected: String,
        in document: ConfigurationDocument
    ) -> ConfigurationDiagnostic {
        diagnostic(
            severity: .error,
            code: .invalidType,
            key: key,
            in: document,
            message: "Configuration key '\(key)' must be \(expected)."
        )
    }

    func diagnostic(
        severity: ConfigurationDiagnosticSeverity,
        code: ConfigurationDiagnosticCode,
        key: String,
        in document: ConfigurationDocument,
        message: String
    ) -> ConfigurationDiagnostic {
        ConfigurationDiagnostic(
            severity: severity,
            code: code,
            key: key,
            line: document.linesByKey[key],
            message: message
        )
    }

}

private struct ResolvedConfigurationValues {
    let theme: ConfigurationTheme
    let report: OwlyConfiguration.Report
    let output: OwlyConfiguration.Output
    let logging: OwlyConfiguration.Logging
    let analytics: OwlyConfiguration.Analytics
    let explain: OwlyConfiguration.Explain
    let ruleSources: OwlyConfiguration.RuleSources
}
