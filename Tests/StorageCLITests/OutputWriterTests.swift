import Foundation
import XCTest

@testable import StorageCLI

final class OutputWriterTests: XCTestCase {
    func testTerminalWriterReturnsHumanMessage() throws {
        let writer = TerminalPrinter(colorMode: .never)
        let document = OutputDocument(
            status: .success,
            message: "Owly is ready.",
            fields: ["command": "version"]
        )

        XCTAssertEqual(writer.format, .terminal)
        XCTAssertEqual(writer.colorMode, .never)
        XCTAssertEqual(try writer.render(document), "Owly is ready.")
    }

    func testJSONWriterProducesStableMachineOutput() throws {
        let writer = JSONPrinter()
        let document = OutputDocument(
            status: .success,
            message: "Owly 0.1.0",
            fields: [
                "version": "0.1.0",
                "command": "version",
            ]
        )

        let first = try writer.render(document)
        let second = try writer.render(document)

        XCTAssertEqual(writer.format, .json)
        XCTAssertEqual(first, second)
        XCTAssertEqual(
            first,
            #"{"fields":{"command":"version","version":"0.1.0"},"message":"Owly 0.1.0","status":"success"}"#
        )
    }

    func testJSONOutputDecodesToOriginalDocument() throws {
        let document = OutputDocument(
            status: .failure,
            message: "Invalid command.",
            fields: ["exitCode": "64"]
        )
        let output = try JSONPrinter().render(document)
        let decoded = try JSONDecoder().decode(
            OutputDocument.self,
            from: Data(output.utf8)
        )

        XCTAssertEqual(decoded, document)
    }
}
