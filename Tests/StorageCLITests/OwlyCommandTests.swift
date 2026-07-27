import XCTest

@testable import StorageCLI

final class OwlyCommandTests: XCTestCase {
    func testCommandUsesTheExpectedExecutableName() {
        XCTAssertEqual(OwlyCommand.configuration.commandName, "owly")
    }
}
