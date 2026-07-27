import XCTest

@testable import StorageCore

final class TreeTests: XCTestCase {
    func testTreeCreationWrapsRootAndBuildsSharedComponents() throws {
        let root = TreeFixtures.sampleRoot()
        let tree = Tree(root: root)

        XCTAssertEqual(tree.root, root)
        XCTAssertEqual(tree.count, 9)
        XCTAssertFalse(tree.isEmpty)
        XCTAssertEqual(tree.index.node(atPath: root.path), root)
        XCTAssertEqual(tree.navigator.children(of: root).count, 4)
        XCTAssertEqual(tree.traversal.depthFirst().count, 9)
        XCTAssertEqual(tree.search.node(matchingExactPath: root.path), root)
    }

    func testEmptyTreeSupportsEveryReadOnlyOperation() {
        let tree = Tree()
        let unknown = TreeFixtures.file(path: "/unknown", name: "unknown", size: 1)

        XCTAssertNil(tree.root)
        XCTAssertEqual(tree.count, 0)
        XCTAssertTrue(tree.isEmpty)
        XCTAssertNil(tree.index.node(atPath: "/"))
        XCTAssertNil(tree.index.node(withID: "/"))
        XCTAssertEqual(tree.index.nodes(named: "root"), [])
        XCTAssertNil(tree.navigator.parent(of: unknown))
        XCTAssertEqual(tree.navigator.children(of: unknown), [])
        XCTAssertEqual(tree.navigator.ancestors(of: unknown), [])
        XCTAssertEqual(tree.navigator.descendants(of: unknown), [])
        XCTAssertEqual(tree.traversal.depthFirst(), [])
        XCTAssertEqual(tree.traversal.breadthFirst(), [])
        XCTAssertEqual(tree.search.nodes(matchingPartialPath: "root"), [])
    }

    func testSingleNodeTreeHasNoRelationshipsBeyondItsRoot() {
        let root = TreeFixtures.file(path: "/single", name: "single", size: 7)
        let tree = Tree(root: root)

        XCTAssertEqual(tree.count, 1)
        XCTAssertEqual(tree.traversal.depthFirst(), [root])
        XCTAssertEqual(tree.traversal.breadthFirst(), [root])
        XCTAssertNil(tree.navigator.parent(of: root))
        XCTAssertEqual(tree.navigator.children(of: root), [])
        XCTAssertEqual(tree.navigator.ancestors(of: root), [])
        XCTAssertEqual(tree.navigator.descendants(of: root), [])
    }

    func testQueriesAndSortingDoNotChangeTheWrappedHierarchy() throws {
        let root = TreeFixtures.sampleRoot()
        let originalChildren = root.children
        let tree = Tree(root: root)

        _ = tree.traversal.breadthFirst()
        _ = tree.search.nodes(matchingPartialName: "log")
        _ = tree.navigator.descendants(of: root)
        var sortedChildren = tree.sorter.sorted(root.children, by: .logicalSize)
        sortedChildren.removeFirst()

        XCTAssertEqual(tree.root, root)
        XCTAssertEqual(tree.root?.children, originalChildren)
        XCTAssertEqual(tree.index.node(atPath: root.path), root)
    }
}
