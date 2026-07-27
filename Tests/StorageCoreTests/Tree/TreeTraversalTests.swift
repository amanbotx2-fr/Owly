import XCTest

@testable import StorageCore

final class TreeTraversalTests: XCTestCase {
    func testDepthFirstTraversalIsDeterministicPreOrder() {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let firstTraversal = tree.traversal.depthFirst().map(\.path)
        let secondTraversal = tree.traversal.depthFirst().map(\.path)

        XCTAssertEqual(firstTraversal, TreeFixtures.depthFirstPaths)
        XCTAssertEqual(secondTraversal, firstTraversal)
    }

    func testBreadthFirstTraversalIsDeterministicLevelOrder() {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let firstTraversal = tree.traversal.breadthFirst().map(\.path)
        let secondTraversal = tree.traversal.breadthFirst().map(\.path)

        XCTAssertEqual(firstTraversal, TreeFixtures.breadthFirstPaths)
        XCTAssertEqual(secondTraversal, firstTraversal)
    }

    func testSubtreeTraversalsStartWithRequestedNode() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let alpha = try XCTUnwrap(tree.index.node(atPath: "/root/alpha"))

        XCTAssertEqual(
            tree.traversal.depthFirst(from: alpha).map(\.path),
            [
                "/root/alpha",
                "/root/alpha/deep",
                "/root/alpha/deep/leaf.bin",
                "/root/alpha/nested.txt",
                "/root/alpha/shared.log",
            ]
        )
        XCTAssertEqual(
            tree.traversal.breadthFirst(from: alpha).map(\.path),
            [
                "/root/alpha",
                "/root/alpha/deep",
                "/root/alpha/nested.txt",
                "/root/alpha/shared.log",
                "/root/alpha/deep/leaf.bin",
            ]
        )
    }

    func testUnknownNodeProducesEmptySubtreeTraversals() {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let unknown = TreeFixtures.file(path: "/unknown", name: "unknown", size: 1)

        XCTAssertEqual(tree.traversal.depthFirst(from: unknown), [])
        XCTAssertEqual(tree.traversal.breadthFirst(from: unknown), [])
    }
}
