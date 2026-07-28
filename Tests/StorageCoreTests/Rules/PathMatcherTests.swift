import XCTest

@testable import StorageCore

final class PathMatcherTests: XCTestCase {
    private let matcher = PathMatcher()
    private let parser = PathPatternParser()

    func testExactPatternMatchesOnlyIdenticalPath() throws {
        let pattern = try parser.parse("~/Library/Caches")

        XCTAssertEqual(
            matcher.match(pattern, against: "~/Library/Caches"),
            .matched
        )
        XCTAssertEqual(
            matcher.match(pattern, against: "~/Library/Caches2"),
            .notMatched
        )
        XCTAssertEqual(
            matcher.match(pattern, against: "~/Library/Caches/"),
            .notMatched
        )
        XCTAssertEqual(
            matcher.match(pattern, against: "~/Library/Caches/item"),
            .notMatched
        )
    }

    func testDirectoryPrefixMatchesItselfAndDescendants() throws {
        let pattern = try parser.parse("~/Library/Developer/Xcode/")

        for candidate in [
            "~/Library/Developer/Xcode/",
            "~/Library/Developer/Xcode/DerivedData",
            "~/Library/Developer/Xcode/Archives/2025",
        ] {
            XCTAssertEqual(matcher.match(pattern, against: candidate), .matched)
        }
    }

    func testDirectoryPrefixRejectsNonDescendants() throws {
        let pattern = try parser.parse("~/Library/Developer/Xcode/")

        for candidate in [
            "~/Library/Developer/XcodeBeta",
            "~/Library/Developer/Xcode-Beta",
            "~/Library/Developer/Xcode",
            "~/Library/Developer",
            "~/Library/Developer/",
        ] {
            XCTAssertEqual(matcher.match(pattern, against: candidate), .notMatched)
        }
    }

    func testDirectoryPrefixRespectsComponentBoundary() throws {
        let pattern = try parser.parse("/foo/")

        XCTAssertEqual(matcher.match(pattern, against: "/foo/"), .matched)
        XCTAssertEqual(matcher.match(pattern, against: "/foo/bar"), .matched)
        XCTAssertEqual(matcher.match(pattern, against: "/foobar"), .notMatched)
        XCTAssertEqual(matcher.match(pattern, against: "/foo-bar"), .notMatched)
        XCTAssertEqual(matcher.match(pattern, against: "/foo"), .notMatched)
    }

    func testMatchingIsCaseSensitive() throws {
        let exact = try parser.parse("~/Library/Caches")
        let prefix = try parser.parse("~/Library/Developer/Xcode/")

        XCTAssertEqual(
            matcher.match(exact, against: "~/library/Caches"),
            .notMatched
        )
        XCTAssertEqual(
            matcher.match(prefix, against: "~/Library/Developer/xcode/DerivedData"),
            .notMatched
        )
        XCTAssertEqual(matcher.comparisonPolicy, .caseSensitive)
        XCTAssertEqual(PathComparisonPolicy.allCases, [.caseSensitive])
    }

    func testMatchesAbsoluteRootedAndHomePrefixedPathsLiterally() throws {
        let rootExact = try parser.parse("/Library")
        let rootPrefix = try parser.parse("/Library/")
        let homeExact = try parser.parse("~/Library")
        let homePrefix = try parser.parse("~/Library/")

        XCTAssertEqual(matcher.match(rootExact, against: "/Library"), .matched)
        XCTAssertEqual(matcher.match(rootPrefix, against: "/Library/Caches"), .matched)
        XCTAssertEqual(matcher.match(homeExact, against: "~/Library"), .matched)
        XCTAssertEqual(matcher.match(homePrefix, against: "~/Library/Caches"), .matched)

        XCTAssertEqual(matcher.match(rootExact, against: "~/Library"), .notMatched)
        XCTAssertEqual(matcher.match(homeExact, against: "/Library"), .notMatched)
        XCTAssertEqual(matcher.match(rootPrefix, against: "/"), .notMatched)
        XCTAssertEqual(matcher.match(homePrefix, against: "~/"), .notMatched)
    }

    func testEmptyCandidateNeverMatchesVersionOnePatterns() throws {
        let exact = try parser.parse("/Library")
        let prefix = try parser.parse("/Library/")

        XCTAssertEqual(matcher.match(exact, against: ""), .notMatched)
        XCTAssertEqual(matcher.match(prefix, against: ""), .notMatched)
    }

    func testMatcherDoesNotNormalizeOrChangeCandidateSeparators() throws {
        let exact = try parser.parse("/Library/Caches")
        let prefix = try parser.parse("/Library/Caches/")

        XCTAssertEqual(
            matcher.match(exact, against: "/Library/./Caches"),
            .notMatched
        )
        XCTAssertEqual(
            matcher.match(exact, against: "/Library//Caches"),
            .notMatched
        )
        XCTAssertEqual(
            matcher.match(prefix, against: "/Library/Caches//nested"),
            .matched
        )
    }

    func testMatchResultsExposeStableTypedOutcomes() {
        XCTAssertEqual(MatchResult.matched.outcome, .matched)
        XCTAssertEqual(MatchResult.notMatched.outcome, .notMatched)
        XCTAssertTrue(MatchResult.matched.isMatch)
        XCTAssertFalse(MatchResult.notMatched.isMatch)
        XCTAssertEqual(MatchResult.Outcome.allCases, [.matched, .notMatched])
        XCTAssertEqual(Set([MatchResult.matched, .matched, .notMatched]).count, 2)
    }

    func testRepeatedMatchingIsDeterministic() throws {
        let exact = try parser.parse("~/Library/Caches")
        let prefix = try parser.parse("~/Library/Developer/Xcode/")

        for _ in 0..<1_000 {
            XCTAssertEqual(
                matcher.match(exact, against: "~/Library/Caches"),
                .matched
            )
            XCTAssertEqual(
                matcher.match(prefix, against: "~/Library/Developer/Xcode/DerivedData"),
                .matched
            )
            XCTAssertEqual(
                matcher.match(prefix, against: "~/Library/Developer/XcodeBeta"),
                .notMatched
            )
        }
    }

    func testLargeRepeatedLoopProducesStableCounts() throws {
        let pattern = try parser.parse("~/Library/Developer/Xcode/")
        let matchingCandidate = "~/Library/Developer/Xcode/DerivedData"
        let nonmatchingCandidate = "~/Library/Developer/XcodeBeta"
        var matchCount = 0

        for index in 0..<100_000 {
            let candidate = index.isMultiple(of: 2) ? matchingCandidate : nonmatchingCandidate
            if matcher.match(pattern, against: candidate).isMatch {
                matchCount += 1
            }
        }

        XCTAssertEqual(matchCount, 50_000)
    }
}
