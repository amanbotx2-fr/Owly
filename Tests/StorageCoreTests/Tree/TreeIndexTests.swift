import XCTest

@testable import StorageCore

final class TreeIndexTests: XCTestCase {
    func testPathAndIdentifierLookupSharePathBasedIdentity() {
        let tree = Tree(root: TreeFixtures.sampleRoot())
        let path = "/root/alpha/deep/leaf.bin"

        XCTAssertEqual(tree.index.node(atPath: path), tree.index.node(withID: path))
        XCTAssertEqual(tree.index.node(atPath: path)?.name, "leaf.bin")
        XCTAssertNil(tree.index.node(atPath: "/missing"))
        XCTAssertNil(tree.index.node(withID: "/missing"))
    }

    func testNameIndexReturnsEveryExactMatchInDeterministicOrder() {
        let tree = Tree(root: TreeFixtures.sampleRoot())

        XCTAssertEqual(
            tree.index.nodes(named: "shared.log").map(\.path),
            ["/root/alpha/shared.log", "/root/shared.log"]
        )
        XCTAssertEqual(tree.index.nodes(named: "Shared.log"), [])
        XCTAssertEqual(tree.index.nodes(named: "missing"), [])
    }

    func testLargeSyntheticTreeBuildsCompleteReusableIndexes() {
        let folderCount = 64
        let filesPerFolder = 32
        let root = TreeFixtures.largeRoot(
            folderCount: folderCount,
            filesPerFolder: filesPerFolder
        )
        let tree = Tree(root: root)
        let expectedCount = 1 + folderCount + (folderCount * filesPerFolder)
        let targetPath = "/large/folder-063/file-063-031.dat"

        XCTAssertEqual(tree.count, expectedCount)
        XCTAssertEqual(tree.index.node(atPath: targetPath)?.name, "file-063-031.dat")
        XCTAssertEqual(tree.index.node(withID: targetPath)?.path, targetPath)
        XCTAssertEqual(tree.index.nodes(named: "file-063-031.dat").map(\.path), [targetPath])
        XCTAssertEqual(tree.traversal.depthFirst().count, expectedCount)
    }
}
