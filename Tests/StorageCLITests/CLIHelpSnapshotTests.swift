import Foundation
import XCTest

@testable import StorageCLI

final class CLIHelpSnapshotTests: XCTestCase {
    private let snapshots: [(command: String, checksum: UInt64)] = [
        ("scan", 14_425_247_801_099_271_398),
        ("doctor", 10_625_316_614_479_251_070),
        ("explain", 3_028_529_523_989_758_837),
        ("search", 4_968_025_464_134_044_601),
        ("applications", 4_301_863_098_191_688_149),
        ("clean", 13_772_353_207_108_327_268),
        ("report", 18_014_031_809_164_709_871),
        ("rules", 6_342_581_718_909_231_282),
        ("packs", 1_212_803_898_388_999_743),
        ("validate-rules", 17_216_949_807_411_801_497),
        ("config", 5_798_158_670_603_486_639),
        ("version", 3_610_463_740_454_394_891),
    ]

    func testEveryCommandHelpMatchesItsExactSnapshot() throws {
        for snapshot in snapshots {
            let help = try XCTUnwrap(
                OwlyCommand.helpMessage(
                    forCommandNamed: snapshot.command
                )
            ).trimmingCharacters(in: .newlines)

            XCTAssertEqual(
                stableChecksum(help),
                snapshot.checksum,
                "Help snapshot changed for '\(snapshot.command)'."
            )
        }
    }

    func testEveryCommandHelpContainsProfessionalSections() throws {
        for snapshot in snapshots {
            let help = try XCTUnwrap(
                OwlyCommand.helpMessage(
                    forCommandNamed: snapshot.command
                )
            )

            for heading in [
                "OVERVIEW:",
                "DESCRIPTION:",
                "EXAMPLES:",
                "OUTPUT:",
                "EXIT CODES:",
                "USAGE:",
                "OPTIONS:",
            ] {
                XCTAssertTrue(
                    help.contains(heading),
                    "\(snapshot.command) help is missing \(heading)"
                )
            }
            XCTAssertTrue(help.contains("  0  Command completed successfully."))
            XCTAssertTrue(help.contains("-h, --help"))
        }
    }

    private func stableChecksum(_ value: String) -> UInt64 {
        value.utf8.reduce(UInt64(14_695_981_039_346_656_037)) {
            ($0 ^ UInt64($1)) &* 1_099_511_628_211
        }
    }
}
