struct ConfigurationEnvironmentResolution: Equatable, Sendable {
    let document: ConfigurationDocument
    let diagnostics: [ConfigurationDiagnostic]
}

/// Applies supported environment variables over file values without mutating either input.
struct ConfigurationEnvironment: Sendable {
    func resolve(
        _ document: ConfigurationDocument,
        environment: [String: String]
    ) -> ConfigurationEnvironmentResolution {
        var state = ConfigurationEnvironmentState(document: document)

        applyEnum(
            "OWLY_THEME",
            key: "theme",
            environment: environment,
            state: &state
        ) {
            ConfigurationTheme(rawValue: $0) != nil
        }
        let globalTheme = environment["OWLY_THEME"]?.lowercased()
        let shouldInheritTheme =
            globalTheme.flatMap(ConfigurationTheme.init(rawValue:)) != nil
            && environment["OWLY_REPORT_THEME"] == nil
        if let globalTheme, shouldInheritTheme {
            state.document = state.document.setting(
                .string(globalTheme),
                for: "report.html.theme"
            )
        }
        applyEnum(
            "OWLY_LOG_LEVEL",
            key: "logging.level",
            environment: environment,
            state: &state
        ) { LogLevel(rawValue: $0) != nil }
        applyEnum(
            "OWLY_REPORT_THEME",
            key: "report.html.theme",
            environment: environment,
            state: &state
        ) { ConfigurationTheme(rawValue: $0) != nil }
        applyEnum(
            "OWLY_COLOR",
            key: "output.color",
            environment: environment,
            state: &state
        ) { ConfigurationColor(rawValue: $0) != nil }
        if let rawValue = environment["OWLY_PROGRESS"] {
            if let value = ConfigurationValidator.parseBoolean(rawValue) {
                state.document = state.document.setting(.boolean(value), for: "output.progress")
            } else {
                state.diagnostics.append(invalidEnvironment("OWLY_PROGRESS", value: rawValue))
            }
        }

        return ConfigurationEnvironmentResolution(
            document: state.document,
            diagnostics: ConfigurationDiagnostic.ordered(state.diagnostics)
        )
    }
}

private extension ConfigurationEnvironment {
    func applyEnum(
        _ variable: String,
        key: String,
        environment: [String: String],
        state: inout ConfigurationEnvironmentState,
        validator: (String) -> Bool
    ) {
        guard let rawValue = environment[variable] else {
            return
        }
        let value = rawValue.lowercased()
        guard validator(value) else {
            state.diagnostics.append(invalidEnvironment(variable, value: rawValue))
            return
        }
        state.document = state.document.setting(.string(value), for: key)
    }

    func invalidEnvironment(_ variable: String, value: String) -> ConfigurationDiagnostic {
        ConfigurationDiagnostic(
            severity: .error,
            code: .invalidEnvironment,
            key: variable,
            line: nil,
            message: "Environment variable \(variable) has unsupported value '\(value)'."
        )
    }
}

private struct ConfigurationEnvironmentState {
    var document: ConfigurationDocument
    var diagnostics: [ConfigurationDiagnostic] = []
}
