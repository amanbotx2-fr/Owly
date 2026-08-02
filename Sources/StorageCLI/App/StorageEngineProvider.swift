import Foundation
import StorageCore

struct CLIStorageEngine: Sendable {
    let storageEngine: StorageEngine
    let runtimeReport: RuleRuntimeReport?

    init(storageEngine: StorageEngine, runtimeReport: RuleRuntimeReport? = nil) {
        self.storageEngine = storageEngine
        self.runtimeReport = runtimeReport
    }

    func analyze(
        path: URL,
        cancellation: ScannerCancellation = ScannerCancellation(),
        progress: ScannerProgressHandler? = nil
    ) async throws -> StorageAnalysis {
        let analysis = try await storageEngine.analyze(
            path: path,
            cancellation: cancellation,
            progress: progress
        )
        guard let runtimeReport else {
            return analysis
        }
        return StorageAnalysis(
            scanResult: analysis.scanResult,
            intelligenceResult: analysis.intelligenceResult,
            ruleRuntimeReport: runtimeReport.hasExternalActivity ? runtimeReport : nil
        )
    }

    func ruleRuntimeReport() throws -> RuleRuntimeReport {
        if let runtimeReport {
            return runtimeReport
        }
        return try storageEngine.ruleRuntimeReport()
    }
}

final class StorageEngineProvider: @unchecked Sendable {
    private let lock = NSLock()
    private let factory: @Sendable () -> CLIStorageEngine
    private var storedEngine: CLIStorageEngine?

    init(engine: StorageEngine) {
        let configured = CLIStorageEngine(storageEngine: engine)
        factory = { configured }
        storedEngine = configured
    }

    init(factory: @escaping @Sendable () -> StorageEngine) {
        self.factory = {
            CLIStorageEngine(storageEngine: factory())
        }
    }

    init(configuredEngine: CLIStorageEngine) {
        factory = { configuredEngine }
        storedEngine = configuredEngine
    }

    func resolve() -> CLIStorageEngine {
        lock.lock()
        defer { lock.unlock() }

        if let storedEngine {
            return storedEngine
        }
        let engine = factory()
        storedEngine = engine
        return engine
    }
}
