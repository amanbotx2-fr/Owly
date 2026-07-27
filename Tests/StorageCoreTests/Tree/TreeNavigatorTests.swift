import XCTest

@testable import StorageCore

final class TreeNavigatorTests: XCTestCase {
    func testParentLookupUsesIndexedRelationships() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let root = try XCTUnwrap(tree.root)
        let alpha = try XCTUnwrap(tree.index.node(atPath: "/root/alpha"))
        let deep = try XCTUnwrap(tree.index.node(atPath: "/root/alpha/deep"))
        let leaf = try XCTUnwrap(tree.index.node(atPath: "/root/alpha/deep/leaf.bin"))

        XCTAssertNil(tree.navigator.parent(of: root))
        XCTAssertEqual(tree.navigator.parent(of: alpha), root)
        XCTAssertEqual(tree.navigator.parent(of: deep), alpha)
        XCTAssertEqual(tree.navigator.parent(of: leaf), deep)
    }

    func testChildLookupReturnsDeterministicPathOrder() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let root = try XCTUnwrap(tree.root)
        let alpha = try XCTUnwrap(tree.index.node(atPath: "/root/alpha"))

        XCTAssertEqual(
            tree.navigator.children(of: root).map(\.path),
            [
                "/root/alpha",
                "/root/beta.txt",
                "/root/shared.log",
                "/root/zeta.log",
            ]
        )
        XCTAssertEqual(
            tree.navigator.children(of: alpha).map(\.path),
            [
                "/root/alpha/deep",
                "/root/alpha/nested.txt",
                "/root/alpha/shared.log",
            ]
        )
    }

    func testAncestorsRunFromRootToImmediateParent() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let leaf = try XCTUnwrap(tree.index.node(atPath: "/root/alpha/deep/leaf.bin"))

        XCTAssertEqual(
            tree.navigator.ancestors(of: leaf).map(\.path),
            ["/root", "/root/alpha", "/root/alpha/deep"]
        )
    }

    func testDescendantsUseDepthFirstOrderAndExcludeStartingNode() throws {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let alpha = try XCTUnwrap(tree.index.node(atPath: "/root/alpha"))

        XCTAssertEqual(
            tree.navigator.descendants(of: alpha).map(\.path),
            [
                "/root/alpha/deep",
                "/root/alpha/deep/leaf.bin",
                "/root/alpha/nested.txt",
                "/root/alpha/shared.log",
            ]
        )
    }

    func testDeeplyNestedTreeNavigatesWithoutRecursiveIndexing() {
        let fixture = TreeFixtures.deepRoot(depth: 256)
        let tree = Tree(root: fixture.root)

        XCTAssertEqual(tree.count, 257)
        XCTAssertEqual(tree.navigator.ancestors(of: fixture.leaf).count, 256)
        XCTAssertEqual(tree.navigator.descendants(of: fixture.root).count, 256)
        XCTAssertEqual(tree.navigator.parent(of: fixture.leaf)?.path, "/deep/255")
    }

    func testUnknownNodeHasNoIndexedRelationships() {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let unknown = TreeFixtures.file(path: "/unknown", name: "unknown", size: 1)

        XCTAssertNil(tree.navigator.parent(of: unknown))
        XCTAssertEqual(tree.navigator.children(of: unknown), [])
        XCTAssertEqual(tree.navigator.ancestors(of: unknown), [])
        XCTAssertEqual(tree.navigator.descendants(of: unknown), [])
    }
}
