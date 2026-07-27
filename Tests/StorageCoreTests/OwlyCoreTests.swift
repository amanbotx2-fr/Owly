import XCTest

@testable import StorageCore

final class OwlyCoreTests: XCTestCase {
    func testProductNameIsAvailableToStorageCoreClients() {
        XCTAssertEqual(OwlyCore.productName, "Owly")
    }
}
