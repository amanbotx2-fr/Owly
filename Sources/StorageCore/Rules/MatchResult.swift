/// The immutable result of comparing one compiled pattern with one candidate path.
///
/// The result is a structure so later matching versions can attach metadata while preserving the
/// stable ``outcome`` API.
public struct MatchResult: Equatable, Hashable, Sendable {
    /// The version-one outcome of a path comparison.
    public enum Outcome: String, CaseIterable, Equatable, Hashable, Sendable {
        /// The candidate satisfies the compiled pattern.
        case matched

        /// The candidate does not satisfy the compiled pattern.
        case notMatched = "not-matched"
    }

    /// The outcome of the comparison.
    public let outcome: Outcome

    /// A matched result with no additional metadata.
    public static let matched = MatchResult(outcome: .matched)

    /// A nonmatching result with no additional metadata.
    public static let notMatched = MatchResult(outcome: .notMatched)

    /// Whether the comparison matched.
    public var isMatch: Bool {
        outcome == .matched
    }

    private init(outcome: Outcome) {
        self.outcome = outcome
    }
}
