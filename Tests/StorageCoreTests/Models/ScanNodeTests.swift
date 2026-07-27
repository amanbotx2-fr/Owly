import Foundation
import XCTest

@testable import StorageCore

final class ScanNodeTests: XCTestCase {
    func testCodableEqualityHashingIdentityAndJSON() throws {
        let node = ModelFixtures.rootNode()
        let json = try assertCodableRoundTrip(node)
        let content = try XCTUnwrap(json["content"] as? [String: Any])
        let children = try XCTUnwrap(json["children"] as? [[String: Any]])
        let changed = ScanNode(
            path: node.path,
            name: "Changed",
            content: node.content,
            children: node.children
        )

        XCTAssertEqual(ScanNode.Content.Kind.allCases, [.file, .folder])
        XCTAssertEqual(node.id, "/Users/example")
        XCTAssertEqual(content["kind"] as? String, "folder")
        XCTAssertNotNil(content["folderMetadata"])
        XCTAssertEqual(children.count, 1)
        assertDistinctHashableValues(node, changed)

        let data = try JSONEncoder().encode(node)
        let decoded = try JSONDecoder().decode(ScanNode.self, from: data)
        guard case .folder(let metadata) = decoded.content else {
            return XCTFail("Expected the root node to decode with folder metadata")
        }
        XCTAssertEqual(metadata, ModelFixtures.folderMetadata())

        let unknownKind = Data(#"{"kind":"unknown"}"#.utf8)
        XCTAssertThrowsError(
            try JSONDecoder().decode(ScanNode.Content.self, from: unknownKind)
        )
    }
}
