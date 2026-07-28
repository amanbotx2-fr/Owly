import Dispatch
import Foundation

enum CLITestError: Error {
    case asynchronousOperationTimedOut
    case missingAsynchronousResult
}

private final class CLIAsyncResultBox<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var storedResult: Result<Value, any Error>?

    func store(_ result: Result<Value, any Error>) {
        lock.lock()
        storedResult = result
        lock.unlock()
    }

    func result() -> Result<Value, any Error>? {
        lock.lock()
        defer { lock.unlock() }
        return storedResult
    }
}

func waitForCLIResult<Value>(
    timeout: TimeInterval = 30,
    operation: @escaping @Sendable () async throws -> Value
) throws -> Value where Value: Sendable {
    let semaphore = DispatchSemaphore(value: 0)
    let resultBox = CLIAsyncResultBox<Value>()

    Task.detached {
        do {
            resultBox.store(.success(try await operation()))
        } catch {
            resultBox.store(.failure(error))
        }
        semaphore.signal()
    }

    guard semaphore.wait(timeout: .now() + timeout) == .success else {
        throw CLITestError.asynchronousOperationTimedOut
    }
    guard let result = resultBox.result() else {
        throw CLITestError.missingAsynchronousResult
    }
    return try result.get()
}
