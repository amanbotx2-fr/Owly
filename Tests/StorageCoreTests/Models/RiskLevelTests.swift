import Foundation
import XCTest

@testable import StorageCore

final class RiskLevelTests: XCTestCase {
    func testCasesAndJSONCoding() throws {
        XCTAssertEqual(RiskLevel.allCases, [.safe, .review, .critical])
        XCTAssertEqual(RiskLevel.safe.rawValue, "safe")
        XCTAssertEqual(RiskLevel.review.rawValue, "review")
        XCTAssertEqual(RiskLevel.critical.rawValue, "critical")
        XCTAssertEqual(Set(RiskLevel.allCases).count, 3)

        for riskLevel in RiskLevel.allCases {
            let data = try JSONEncoder().encode(riskLevel)
            let decoded = try JSONDecoder().decode(RiskLevel.self, from: data)
            let json = try XCTUnwrap(String(data: data, encoding: .utf8))

            XCTAssertEqual(decoded, riskLevel)
            XCTAssertEqual(json, "\"\(riskLevel.rawValue)\"")
        }

        let unknownRiskLevel = Data(#""unknown""#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(RiskLevel.self, from: unknownRiskLevel))
    }
}
