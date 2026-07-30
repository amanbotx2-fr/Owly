/// Storage categories supported by Owly rule-file schemas.
public enum RuleCategory: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Temporary application or operating-system cache data.
    case cache

    /// Reproducible compiler, build, or derived artifacts.
    case buildArtifact = "build-artifact"

    /// Persistent data owned by an application.
    case applicationData = "application-data"

    /// Data produced by a developer tool or development workflow.
    case developerTool = "developer-tool"

    /// Downloaded files that may be obtained again.
    case downloads

    /// Audio, video, image, or other media content.
    case media

    /// Diagnostic or operational log files.
    case logs

    /// Data owned by macOS or another system component.
    case system

    /// Documents or other user-created data.
    case userData = "user-data"

    /// Content that does not fit another version-one category.
    case other
}

/// Version policy for declarative Owly rule files.
public enum RuleSchema {
    /// The version emitted by newly authored rule files.
    public static let currentVersion = RuleVersion.version2

    /// Every rule-file version understood by this release.
    public static let supportedVersions: Set<RuleVersion> = [.version1, .version2]

    /// The priority values accepted as version-two metadata.
    public static let supportedPriorityRange = 0...1_000

    /// The deterministic rule version assigned while adapting version-one documents.
    public static let version1MetadataVersion = "1.0.0"

    /// The priority assigned while adapting version-one documents.
    public static let version1Priority = 0

    /// Returns whether a rule-file version is supported by this release.
    public static func supports(_ version: RuleVersion) -> Bool {
        supportedVersions.contains(version)
    }
}
