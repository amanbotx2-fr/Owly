import Foundation

/// Theme preferences available to persistent CLI configuration.
enum ConfigurationTheme: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case auto
    case light
    case dark
}

/// Default report formats available to persistent CLI configuration.
enum ConfigurationReportFormat: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case markdown
    case json
    case csv
    case html

    var reportFormat: ReportFormat {
        switch self {
        case .markdown: .markdown
        case .json: .json
        case .csv: .csv
        case .html: .html
        }
    }
}

/// Terminal color policies available to persistent CLI configuration.
enum ConfigurationColor: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case auto
    case always
    case never

    var colorMode: ColorMode {
        switch self {
        case .auto: .automatic
        case .always: .always
        case .never: .never
        }
    }
}

/// Immutable persistent preferences resolved during CLI startup.
struct OwlyConfiguration: Codable, Equatable, Hashable, Sendable {
    struct Report: Codable, Equatable, Hashable, Sendable {
        struct HTML: Codable, Equatable, Hashable, Sendable {
            let theme: ConfigurationTheme
            let open: Bool
        }

        let defaultFormat: ConfigurationReportFormat
        let html: HTML
    }

    struct Output: Codable, Equatable, Hashable, Sendable {
        let color: ConfigurationColor
        let progress: Bool
        let unicode: Bool
        let timestamps: Bool
    }

    struct Logging: Codable, Equatable, Hashable, Sendable {
        let level: LogLevel
    }

    struct Analytics: Codable, Equatable, Hashable, Sendable {
        let enabled: Bool
        let applicationLimit: Int
    }

    struct Explain: Codable, Equatable, Hashable, Sendable {
        let verbose: Bool
    }

    struct RuleSources: Codable, Equatable, Hashable, Sendable {
        let packsEnabled: Bool
        let customRulesEnabled: Bool
        let strictValidation: Bool
    }

    let theme: ConfigurationTheme
    let report: Report
    let output: Output
    let logging: Logging
    let analytics: Analytics
    let explain: Explain
    let ruleSources: RuleSources

    var cliDefaults: CLIConfiguration {
        CLIConfiguration(
            colorMode: output.color.colorMode,
            logLevel: logging.level,
            timestamps: output.timestamps
        )
    }
}
