/// The matching semantics encoded by a version-one path pattern.
public enum PathPatternKind: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    /// A pattern describing one path exactly.
    case exact

    /// A directory pattern describing paths beneath the directory.
    case directoryPrefix = "directory-prefix"
}
