/// Comparison policies supported by ``PathMatcher``.
public enum PathComparisonPolicy: String, CaseIterable, Equatable, Hashable, Sendable {
    /// Compares every path character with case sensitivity.
    case caseSensitive = "case-sensitive"
}

/// Compares compiled path patterns with candidate path strings.
///
/// Matching is deterministic and purely lexical. The matcher does not validate or normalize
/// candidates, expand home-directory markers, change separators, resolve symbolic links, or access
/// the filesystem.
public struct PathMatcher: Sendable {
    /// The comparison policy applied by this matcher.
    public let comparisonPolicy: PathComparisonPolicy

    /// Creates an immutable matcher.
    public init(comparisonPolicy: PathComparisonPolicy = .caseSensitive) {
        self.comparisonPolicy = comparisonPolicy
    }

    /// Compares one compiled pattern with one candidate path.
    public func match(
        _ pattern: PathPattern,
        against candidatePath: String
    ) -> MatchResult {
        switch comparisonPolicy {
        case .caseSensitive:
            matchCaseSensitively(pattern, against: candidatePath)
        }
    }

    private func matchCaseSensitively(
        _ pattern: PathPattern,
        against candidatePath: String
    ) -> MatchResult {
        let isMatch =
            switch pattern.kind {
            case .exact:
                candidatePath == pattern.original
            case .directoryPrefix:
                candidatePath == pattern.original || candidatePath.hasPrefix(pattern.original)
            }

        return isMatch ? .matched : .notMatched
    }
}
