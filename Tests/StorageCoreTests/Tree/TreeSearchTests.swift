import XCTest

@testable import StorageCore

final class TreeSearchTests: XCTestCase {
    func testExactPathSearchUsesThePathIndex() {
        let tree = Tree(root: TreeFixtures.sampleRoot())

        XCTAssertEqual(
            tree.search.node(matchingExactPath: "/root/alpha/nested.txt")?.name,
            "nested.txt"
        )
        XCTAssertNil(tree.search.node(matchingExactPath: "/root/ALPHA/nested.txt"))
        XCTAssertNil(tree.search.node(matchingExactPath: "/missing"))
    }

    func testPartialPathSearchSupportsCaseSensitivity() {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let expectedPaths = [
            "/root/alpha",
            "/root/alpha/deep",
            "/root/alpha/deep/leaf.bin",
            "/root/alpha/nested.txt",
            "/root/alpha/shared.log",
        ]

        XCTAssertEqual(
            tree.search.nodes(matchingPartialPath: "ALPHA").map(\.path),
            expectedPaths
        )
        XCTAssertEqual(
            tree.search.nodes(
                matchingPartialPath: "ALPHA",
                caseSensitive: true
            ),
            []
        )
    }

    func testExactNameSearchReturnsDuplicateNames() {
        let tree = Tree(root: TreeFixtures.sampleRoot())

        XCTAssertEqual(
            tree.search.nodes(matchingExactName: "shared.log").map(\.path),
            ["/root/alpha/shared.log", "/root/shared.log"]
        )
        XCTAssertEqual(tree.search.nodes(matchingExactName: "SHARED.LOG"), [])
    }

    func testPartialNameSearchIsDeterministicAndCaseInsensitiveByDefault() {
        let tree = Tree(root: TreeFixtures.sampleRoot())

        XCTAssertEqual(
            tree.search.nodes(matchingPartialName: ".LOG").map(\.path),
            [
                "/root/alpha/shared.log",
                "/root/shared.log",
                "/root/zeta.log",
            ]
        )
        XCTAssertEqual(
            tree.search.nodes(
                matchingPartialName: ".LOG",
                caseSensitive: true
            ),
            []
        )
    }

    func testEmptyPartialSearchDoesNotMatchEveryNode() {
        let tree = Tree(root: TreeFixtures.sampleRoot())

        XCTAssertEqual(tree.search.nodes(matchingPartialPath: ""), [])
        XCTAssertEqual(tree.search.nodes(matchingPartialName: ""), [])
    }
}
