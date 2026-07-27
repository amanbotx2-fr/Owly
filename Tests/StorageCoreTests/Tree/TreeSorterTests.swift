import XCTest

@testable import StorageCore

final class TreeSorterTests: XCTestCase {
    func testSortsByNameInBothDirectionsWithoutChangingInput() {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let nodes = tree.root?.children ?? []
        let originalNodes = nodes

        XCTAssertEqual(
            tree.sorter.sorted(nodes, by: .name).map(\.name),
            ["alpha", "beta.txt", "shared.log", "zeta.log"]
        )
        XCTAssertEqual(
            tree.sorter.sorted(nodes, by: .name, direction: .descending).map(\.name),
            ["zeta.log", "shared.log", "beta.txt", "alpha"]
        )
        XCTAssertEqual(nodes, originalNodes)
    }

    func testSortsByFullPathDeterministically() {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let nodes = tree.root?.children ?? []

        XCTAssertEqual(
            tree.sorter.sorted(nodes, by: .path).map(\.path),
            [
                "/root/alpha",
                "/root/beta.txt",
                "/root/shared.log",
                "/root/zeta.log",
            ]
        )
        XCTAssertEqual(
            tree.sorter.sorted(nodes, by: .path, direction: .descending).map(\.path),
            [
                "/root/zeta.log",
                "/root/shared.log",
                "/root/beta.txt",
                "/root/alpha",
            ]
        )
    }

    func testSortsFilesAndFoldersByExistingLogicalSize() {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let nodes = tree.root?.children ?? []

        XCTAssertEqual(
            tree.sorter.sorted(nodes, by: .logicalSize).map(\.path),
            [
                "/root/shared.log",
                "/root/beta.txt",
                "/root/alpha",
                "/root/zeta.log",
            ]
        )
        XCTAssertEqual(
            tree.sorter.sorted(
                nodes,
                by: .logicalSize,
                direction: .descending
            ).map(\.path),
            [
                "/root/zeta.log",
                "/root/alpha",
                "/root/beta.txt",
                "/root/shared.log",
            ]
        )
    }

    func testEqualPrimaryValuesUsePathAsDeterministicTieBreaker() {
        let later = TreeFixtures.file(path: "/same/b", name: "same", size: 5)
        let earlier = TreeFixtures.file(path: "/same/a", name: "same", size: 5)
        let sorter = TreeSorter()

        XCTAssertEqual(
            sorter.sorted([later, earlier], by: .name).map(\.path),
            ["/same/a", "/same/b"]
        )
        XCTAssertEqual(
            sorter.sorted(
                [later, earlier],
                by: .logicalSize,
                direction: .descending
            ).map(\.path),
            ["/same/a", "/same/b"]
        )
    }

    func testSortOptionsExposeAllSupportedCases() {
        XCTAssertEqual(TreeSorter.Criterion.allCases, [.name, .path, .logicalSize])
        XCTAssertEqual(TreeSorter.Direction.allCases, [.ascending, .descending])
    }
}
