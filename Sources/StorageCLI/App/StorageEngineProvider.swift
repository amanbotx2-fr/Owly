import Foundation
import StorageCore

final class StorageEngineProvider: @unchecked Sendable {
    private let lock = NSLock()
    private let factory: @Sendable () -> StorageEngine
    private var storedEngine: StorageEngine?

    init(engine: StorageEngine) {
        factory = { engine }
        storedEngine = engine
    }

    init(factory: @escaping @Sendable () -> StorageEngine) {
        self.factory = factory
    }

    func resolve() -> StorageEngine {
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
