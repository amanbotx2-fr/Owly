enum ConfigurationDefaults {
    static let keyOrder = [
        "theme",
        "report.default",
        "report.html.theme",
        "report.html.open",
        "output.color",
        "output.progress",
        "output.unicode",
        "output.timestamps",
        "logging.level",
        "analytics.enabled",
        "analytics.applicationLimit",
        "explain.verbose",
        "packs.enabled",
        "customRules.enabled",
        "validation.strict",
    ]

    static let sections: Set<String> = [
        "report", "output", "logging", "analytics", "explain", "packs", "customRules",
        "validation",
    ]

    static let configuration = OwlyConfiguration(
        theme: .auto,
        report: OwlyConfiguration.Report(
            defaultFormat: .markdown,
            html: OwlyConfiguration.Report.HTML(
                theme: .auto,
                open: false
            )
        ),
        output: OwlyConfiguration.Output(
            color: .auto,
            progress: true,
            unicode: true,
            timestamps: false
        ),
        logging: OwlyConfiguration.Logging(level: .error),
        analytics: OwlyConfiguration.Analytics(
            enabled: true,
            applicationLimit: 10
        ),
        explain: OwlyConfiguration.Explain(verbose: false),
        ruleSources: OwlyConfiguration.RuleSources(
            packsEnabled: true,
            customRulesEnabled: true,
            strictValidation: true
        )
    )

    static let document = ConfigurationDocument(
        values: [
            "theme": .string("auto"),
            "report.default": .string("markdown"),
            "report.html.theme": .string("auto"),
            "report.html.open": .boolean(false),
            "output.color": .string("auto"),
            "output.progress": .boolean(true),
            "output.unicode": .boolean(true),
            "output.timestamps": .boolean(false),
            "logging.level": .string("error"),
            "analytics.enabled": .boolean(true),
            "analytics.applicationLimit": .integer(10),
            "explain.verbose": .boolean(false),
            "packs.enabled": .boolean(true),
            "customRules.enabled": .boolean(true),
            "validation.strict": .boolean(true),
        ],
        declaredSections: sections
    )
}
