import XCTest

@testable import StorageCLI

final class CleanupExecutorTests: XCTestCase {
    func testExecutorRevalidatesAndDeletesEveryStillSafeItem() throws {
        let analysis = try CleanCommandFixtures.analysis()
        let plan = CleanupPlanner().plan(
            from: analysis,
            isDryRun: false
        )
        let fileSystem = CleanupFileSystemStub(
            existingPaths: Set(CleanCommandFixtures.eligiblePaths)
        )

        let output = try waitForCLIResult {
            await CleanupExecutor(fileSystem: fileSystem).execute(
                plan: plan,
                refreshedAnalysis: analysis
            )
        }
        let removals = try waitForCLIResult {
            await fileSystem.removals()
        }

        XCTAssertEqual(output.deletedItems.map(\.path), plan.items.map(\.path))
        XCTAssertEqual(output.deletedCount, 3)
        XCTAssertEqual(output.skippedCount, 0)
        XCTAssertEqual(output.failedCount, 0)
        XCTAssertEqual(output.recoveredBytes, 900)
        XCTAssertEqual(removals, plan.items.map(\.path))
    }

    func testExecutorSkipsMissingAndDisqualifiedStaleItems() throws {
        let initialAnalysis = try CleanCommandFixtures.analysis()
        let refreshedAnalysis = try CleanCommandFixtures.analysis(
            scanResult: CleanCommandFixtures.scanResult(
                includeCache: false,
                includeZeta: false
            )
        )
        let plan = CleanupPlanner().plan(
            from: initialAnalysis,
            isDryRun: false
        )
        let fileSystem = CleanupFileSystemStub(
            existingPaths: [
                CleanCommandFixtures.alphaPath,
                CleanCommandFixtures.zetaPath,
            ]
        )

        let output = try waitForCLIResult {
            await CleanupExecutor(fileSystem: fileSystem).execute(
                plan: plan,
                refreshedAnalysis: refreshedAnalysis
            )
        }

        XCTAssertEqual(
            output.deletedItems.map(\.path),
            [CleanCommandFixtures.alphaPath]
        )
        XCTAssertEqual(
            output.skippedItems,
            [
                CleanSkippedItemOutput(
                    path: CleanCommandFixtures.cachePath,
                    reason: .noLongerExists
                ),
                CleanSkippedItemOutput(
                    path: CleanCommandFixtures.zetaPath,
                    reason: .noLongerQualifies
                ),
            ]
        )
        XCTAssertEqual(output.failedItems, [])
        XCTAssertEqual(output.recoveredBytes, 100)
    }

    func testExecutorContinuesAfterIndividualDeletionFailure() throws {
        let analysis = try CleanCommandFixtures.analysis()
        let plan = CleanupPlanner().plan(
            from: analysis,
            isDryRun: false
        )
        let fileSystem = CleanupFileSystemStub(
            existingPaths: Set(CleanCommandFixtures.eligiblePaths),
            failingPaths: [CleanCommandFixtures.cachePath]
        )

        let output = try waitForCLIResult {
            await CleanupExecutor(fileSystem: fileSystem).execute(
                plan: plan,
                refreshedAnalysis: analysis
            )
        }
        let removals = try waitForCLIResult {
            await fileSystem.removals()
        }

        XCTAssertEqual(
            output.failedItems,
            [
                CleanFailedItemOutput(
                    path: CleanCommandFixtures.cachePath,
                    reason: .deletionFailed
                )
            ]
        )
        XCTAssertEqual(
            output.deletedItems.map(\.path),
            [
                CleanCommandFixtures.alphaPath,
                CleanCommandFixtures.zetaPath,
            ]
        )
        XCTAssertEqual(
            removals,
            [
                CleanCommandFixtures.alphaPath,
                CleanCommandFixtures.zetaPath,
            ]
        )
        XCTAssertEqual(output.recoveredBytes, 400)
    }

    func testEmptyPlanPerformsNoFilesystemOperations() throws {
        let analysis = try CleanCommandFixtures.analysis(
            scanResult: CleanCommandFixtures.emptyScanResult()
        )
        let plan = CleanupPlanner().plan(
            from: analysis,
            isDryRun: false
        )
        let fileSystem = CleanupFileSystemStub(existingPaths: [])

        let output = try waitForCLIResult {
            await CleanupExecutor(fileSystem: fileSystem).execute(
                plan: plan,
                refreshedAnalysis: analysis
            )
        }
        let checks = try waitForCLIResult {
            await fileSystem.existenceChecks()
        }

        XCTAssertEqual(output.deletedCount, 0)
        XCTAssertEqual(output.skippedCount, 0)
        XCTAssertEqual(output.failedCount, 0)
        XCTAssertEqual(output.recoveredBytes, 0)
        XCTAssertEqual(checks, [])
    }
}
