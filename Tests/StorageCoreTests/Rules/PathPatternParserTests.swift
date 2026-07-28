import XCTest

@testable import StorageCore

final class PathPatternParserTests: XCTestCase {
    private let parser = PathPatternParser()

    func testParsesValidExactPathsWithoutChangingTheirText() throws {
        let patterns = [
            "~/Library/Application Support/Docker",
            "/Library/Application Support/Xcode",
            "~/Library/应用程序数据/Café",
        ]

        for text in patterns {
            let pattern = try parser.parse(text)

            XCTAssertEqual(pattern.original, text)
            XCTAssertEqual(pattern.kind, .exact)
        }
    }

    func testParsesTrailingSlashAsDirectoryPrefix() throws {
        let patterns = [
            "~/Library/Developer/Xcode/",
            "/Library/Caches/",
        ]

        for text in patterns {
            let pattern = try parser.parse(text)

            XCTAssertEqual(pattern.original, text)
            XCTAssertEqual(pattern.kind, .directoryPrefix)
        }
    }

    func testRejectsEmptyAndWhitespaceOnlyPatterns() {
        XCTAssertThrowsError(try parser.parse("")) { error in
            XCTAssertEqual(error as? PathPatternError, .emptyPattern)
        }
        XCTAssertThrowsError(try parser.parse(" \t\n ")) { error in
            XCTAssertEqual(error as? PathPatternError, .whitespaceOnlyPattern)
        }
    }

    func testRejectsRelativeAndMalformedRoots() {
        let relative = "Library/Caches"

        XCTAssertThrowsError(try parser.parse(relative)) { error in
            XCTAssertEqual(
                error as? PathPatternError,
                .pathMustBeAbsolute(pattern: relative)
            )
        }

        for malformed in ["~", "~/", "~other/Library", "/"] {
            XCTAssertThrowsError(try parser.parse(malformed)) { error in
                XCTAssertEqual(
                    error as? PathPatternError,
                    .malformedPrefix(pattern: malformed)
                )
            }
        }
    }

    func testRejectsDuplicatedSeparators() {
        for malformed in [
            "~/Library//Caches",
            "/Library///Caches/",
        ] {
            XCTAssertThrowsError(try parser.parse(malformed)) { error in
                XCTAssertEqual(
                    error as? PathPatternError,
                    .duplicatedSeparator(pattern: malformed)
                )
            }
        }
    }

    func testRejectsComponentsThatRequireNormalization() {
        let patternsAndComponents = [
            ("~/Library/./Caches", "."),
            ("/Library/Caches/../Logs", ".."),
        ]

        for (malformed, component) in patternsAndComponents {
            XCTAssertThrowsError(try parser.parse(malformed)) { error in
                XCTAssertEqual(
                    error as? PathPatternError,
                    .invalidComponent(component: component, pattern: malformed)
                )
            }
        }
    }

    func testRejectsUnsupportedFutureSyntax() {
        let patternsAndTokens = [
            ("~/Library/**", "**"),
            ("~/Library/*/Caches", "*"),
            ("~/Library/App?", "?"),
            ("~/Library/[ABC]", "["),
            ("~/Library/{A,B}", "{"),
            ("!~/Library/Caches", "!"),
            ("glob:~/Library/Caches", "glob:"),
            ("regex:^/Library", "regex:"),
            ("exclude:~/Library/Caches", "exclude:"),
        ]

        for (unsupported, token) in patternsAndTokens {
            XCTAssertThrowsError(try parser.parse(unsupported)) { error in
                XCTAssertEqual(
                    error as? PathPatternError,
                    .unsupportedSyntax(token: token, pattern: unsupported)
                )
            }
        }
    }

    func testRejectsControlCharactersAndInvalidUTF8() {
        let controlCharacter = "~/Library/\u{0000}Caches"

        XCTAssertThrowsError(try parser.parse(controlCharacter)) { error in
            XCTAssertEqual(
                error as? PathPatternError,
                .controlCharacter(pattern: controlCharacter)
            )
        }
        XCTAssertThrowsError(try parser.parse(utf8: [0xC3, 0x28])) { error in
            XCTAssertEqual(error as? PathPatternError, .invalidUTF8)
        }
    }

    func testParsesCollectionsInOrderAndDeterministically() throws {
        let source = [
            "~/Library/Application Support/Docker",
            "~/Library/Developer/Xcode/",
            "/Library/Caches",
        ]
        let expected = try parser.parse(source)

        XCTAssertEqual(expected.map(\.original), source)
        for _ in 0..<100 {
            XCTAssertEqual(try parser.parse(source), expected)
        }
    }
}
