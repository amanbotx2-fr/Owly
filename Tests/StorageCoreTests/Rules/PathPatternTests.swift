import Foundation
import XCTest

@testable import StorageCore

final class PathPatternTests: XCTestCase {
    private let parser = PathPatternParser()

    func testKindsExposeStableCodableValues() throws {
        XCTAssertEqual(PathPatternKind.allCases, [.exact, .directoryPrefix])
        XCTAssertEqual(PathPatternKind.exact.rawValue, "exact")
        XCTAssertEqual(PathPatternKind.directoryPrefix.rawValue, "directory-prefix")

        let data = try JSONEncoder().encode(PathPatternKind.directoryPrefix)
        let decoded = try JSONDecoder().decode(PathPatternKind.self, from: data)

        XCTAssertEqual(decoded, .directoryPrefix)
    }

    func testCodableRoundTripUsesTheOriginalSingleStringRepresentation() throws {
        for text in [
            "~/Library/Application Support/Docker",
            "~/Library/Developer/Xcode/",
        ] {
            let pattern = try parser.parse(text)
            let data = try JSONEncoder().encode(pattern)
            let decoded = try JSONDecoder().decode(PathPattern.self, from: data)
            let encodedString = try JSONDecoder().decode(String.self, from: data)

            XCTAssertEqual(decoded, pattern)
            XCTAssertEqual(encodedString, text)
        }
    }

    func testDecodingAlwaysValidatesThePersistedPattern() throws {
        let unsupportedData = try JSONEncoder().encode("~/Library/**")

        XCTAssertThrowsError(
            try JSONDecoder().decode(PathPattern.self, from: unsupportedData)
        ) { error in
            XCTAssertEqual(
                error as? PathPatternError,
                .unsupportedSyntax(token: "**", pattern: "~/Library/**")
            )
        }
    }

    func testEqualityAndHashingUseOriginalTextAndKind() throws {
        let first = try parser.parse("~/Library/Caches")
        let same = try parser.parse("~/Library/Caches")
        let prefix = try parser.parse("~/Library/Caches/")
        let absolute = try parser.parse("/Library/Caches")
        let values: Set<PathPattern> = [first, same, prefix, absolute]

        XCTAssertEqual(first, same)
        XCTAssertNotEqual(first, prefix)
        XCTAssertNotEqual(first, absolute)
        XCTAssertEqual(values.count, 3)
        XCTAssertTrue(values.contains(first))
        XCTAssertTrue(values.contains(prefix))
        XCTAssertTrue(values.contains(absolute))
    }

    func testParserPreservesTildeAndUnicodeWithoutNormalization() throws {
        let original = "~/Library/Cafe\u{301}/Application Support"
        let pattern = try parser.parse(original)

        XCTAssertEqual(pattern.original, original)
        XCTAssertTrue(pattern.original.hasPrefix("~/"))
        XCTAssertEqual(Array(pattern.original.unicodeScalars), Array(original.unicodeScalars))
    }
}
