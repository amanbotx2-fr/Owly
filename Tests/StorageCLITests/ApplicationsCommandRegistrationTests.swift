import XCTest

@testable import StorageCLI

final class ApplicationsCommandRegistrationTests: XCTestCase {
    func testParsesApplicationLookupAndPresentationOptions() throws {
        let command = try XCTUnwrap(
            try OwlyCommand.parseAsRoot([
                "applications",
                "chrome",
                "--json",
                "--pretty",
                "--verbose",
            ]) as? ApplicationsCommand
        )

        XCTAssertEqual(command.application, "chrome")
        XCTAssertTrue(command.globalOptions.json)
        XCTAssertTrue(command.globalOptions.pretty)
        XCTAssertTrue(command.globalOptions.verbose)
    }
}
