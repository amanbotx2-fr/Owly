/// Immutable storage attribution for one application named by rule metadata.
struct ApplicationStatistics: Equatable, Sendable {
    /// The exact application name supplied by matched rule metadata.
    let application: String

    /// The number of directly recognized nodes attributed to the application.
    let recognizedNodes: UInt64

    /// Nonoverlapping logical bytes attributed to the application.
    let logicalBytes: UInt64
}
