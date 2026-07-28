/// Immutable configuration for one ``StorageEngine`` instance.
public struct StorageEngineConfiguration: Codable, Equatable, Hashable, Sendable {
    /// The source from which the façade obtains validated storage rules.
    public enum RuleSource: Codable, Equatable, Hashable, Sendable {
        /// Load the rule documents bundled with StorageCore.
        case bundled

        /// Use an already validated rule collection supplied by the caller.
        case provided([Rule])
    }

    /// Filesystem discovery options used for every analysis.
    public let scannerConfiguration: ScannerConfiguration

    /// The immutable source of rules used during analysis.
    public let ruleSource: RuleSource

    /// Creates façade configuration from scanner options and a rule source.
    public init(
        scannerConfiguration: ScannerConfiguration = ScannerConfiguration(),
        ruleSource: RuleSource = .bundled
    ) {
        self.scannerConfiguration = scannerConfiguration
        self.ruleSource = ruleSource
    }
}
