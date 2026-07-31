/// Stable process exit codes used by Owly's application boundary.
public enum CLIExitCode: Int32, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// Successful command completion.
    case success = 0

    /// An unexpected validation-command failure.
    case generalFailure = 1

    /// One or more custom-rule validation errors were found.
    case validationFailed = 2

    /// Invalid command-line syntax or configuration.
    case usage = 64

    /// Invalid or unavailable analysis data.
    case dataError = 65

    /// A requested input path is unavailable.
    case noInput = 66

    /// A command is registered but unavailable in the current application state.
    case unavailable = 69

    /// An internal application or output failure.
    case software = 70

    /// The process lacks permission to access the requested input.
    case noPermission = 77

    /// Whether the code represents successful completion.
    public var isSuccess: Bool {
        self == .success
    }
}
