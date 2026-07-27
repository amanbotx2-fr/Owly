import Dispatch
import Foundation
import XCTest

@testable import StorageCore

final class ScannerTestDirectory {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("OwlyScannerTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: url,
            withIntermediateDirectories: true
        )
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    @discardableResult
    func createDirectory(at relativePath: String) throws -> URL {
        let directory = url.appendingPathComponent(relativePath, isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        return directory
    }

    @discardableResult
    func createFile(at relativePath: String, size: Int) throws -> URL {
        let file = url.appendingPathComponent(relativePath, isDirectory: false)
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        guard
            FileManager.default.createFile(
                atPath: file.path,
                contents: Data(repeating: 0xA5, count: size)
            )
        else {
            throw ScannerTestError.couldNotCreateFile(file.path)
        }
        return file
    }

    @discardableResult
    func createSymbolicLink(at relativePath: String, destination: URL) throws -> URL {
        let link = url.appendingPathComponent(relativePath, isDirectory: false)
        try FileManager.default.createSymbolicLink(
            at: link,
            withDestinationURL: destination
        )
        return link
    }
}

enum ScannerTestError: Error {
    case couldNotCreateFile(String)
    case asynchronousOperationTimedOut
    case missingAsynchronousResult
}

final class ScannerProgressRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var storedSnapshots: [ScannerProgress] = []

    var snapshots: [ScannerProgress] {
        lock.lock()
        defer { lock.unlock() }
        return storedSnapshots
    }

    func record(_ progress: ScannerProgress) {
        lock.lock()
        storedSnapshots.append(progress)
        lock.unlock()
    }
}

private final class AsyncResultBox<Value>: @unchecked Sendable {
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

func waitForAsyncResult<Value>(
    timeout: TimeInterval = 30,
    operation: @escaping @Sendable () async throws -> Value
) throws -> Value where Value: Sendable {
    let semaphore = DispatchSemaphore(value: 0)
    let resultBox = AsyncResultBox<Value>()

    Task.detached {
        do {
            resultBox.store(.success(try await operation()))
        } catch {
            resultBox.store(.failure(error))
        }
        semaphore.signal()
    }

    guard semaphore.wait(timeout: .now() + timeout) == .success else {
        throw ScannerTestError.asynchronousOperationTimedOut
    }
    guard let result = resultBox.result() else {
        throw ScannerTestError.missingAsynchronousResult
    }
    return try result.get()
}

func child(named name: String, in node: ScanNode) throws -> ScanNode {
    try XCTUnwrap(node.children.first { $0.name == name })
}

func fileMetadata(in node: ScanNode) throws -> FileMetadata {
    guard case .file(let metadata) = node.content else {
        throw ScannerTestError.missingAsynchronousResult
    }
    return metadata
}

func folderMetadata(in node: ScanNode) throws -> FolderMetadata {
    guard case .folder(let metadata) = node.content else {
        throw ScannerTestError.missingAsynchronousResult
    }
    return metadata
}
