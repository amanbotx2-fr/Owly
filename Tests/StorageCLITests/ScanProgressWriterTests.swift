import Dispatch
import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class ScanProgressWriterTests: XCTestCase {
    func testTerminalProgressRenderingIsDeterministicAndClearsAfterFinish() {
        let sink = ProgressTextSink()
        let writer = TerminalScanProgressWriter(
            currentTime: { 10 },
            sink: { sink.append($0) }
        )
        let start = ScannerProgress(
            currentPath: "/fixture",
            processedFiles: 0,
            processedFolders: 0,
            bytesScanned: 0,
            percentage: 0
        )
        let middle = ScannerProgress(
            currentPath: "/fixture/item",
            processedFiles: 1,
            processedFolders: 0,
            bytesScanned: 2_048,
            percentage: nil
        )

        writer.update(start)
        writer.update(middle)
        writer.finish()

        XCTAssertEqual(
            sink.values,
            [
                [
                    "Scanning... [░░░░░░░░░░░░░░░░░░░░░░░░] 0%",
                    "Folders : 0",
                    "Files   : 0",
                    "Size    : 0 B",
                    "Elapsed : 0.0 s",
                ].joined(separator: "\n"),
                clearBlock
                    + [
                        "Scanning... [░░░░░░░░░░░░░░░░░░░░░░░░] working",
                        "Folders : 0",
                        "Files   : 1",
                        "Size    : 2.0 KiB",
                        "Elapsed : 0.0 s",
                    ].joined(separator: "\n"),
                clearBlock,
            ]
        )
    }

    func testTerminalProgressWriterSerializesConcurrentUpdates() {
        let sink = ProgressTextSink()
        let writer = TerminalScanProgressWriter(
            currentTime: { 0 },
            sink: { sink.append($0) }
        )

        DispatchQueue.concurrentPerform(iterations: 200) { index in
            writer.update(
                ScannerProgress(
                    currentPath: "/fixture/\(index)",
                    processedFiles: UInt64(index),
                    processedFolders: 0,
                    bytesScanned: UInt64(index),
                    percentage: nil
                )
            )
        }
        writer.finish()

        XCTAssertTrue((2...201).contains(sink.values.count))
        XCTAssertEqual(sink.values.last, clearBlock)
    }

    func testTerminalProgressCoalescesHighFrequencySnapshots() {
        let sink = ProgressTextSink()
        let writer = TerminalScanProgressWriter(
            minimumItemDelta: 100,
            currentTime: { 0 },
            sink: { sink.append($0) }
        )

        for itemCount in [0, 1, 99, 100, 199, 200] {
            writer.update(
                ScannerProgress(
                    currentPath: "/fixture/\(itemCount)",
                    processedFiles: UInt64(itemCount),
                    processedFolders: 0,
                    bytesScanned: UInt64(itemCount),
                    percentage: itemCount == 0 ? 0 : nil
                )
            )
        }
        writer.finish()

        XCTAssertEqual(sink.values.count, 4)
        XCTAssertTrue(sink.values[1].contains("Files   : 100"))
        XCTAssertTrue(sink.values[2].contains("Files   : 200"))
        XCTAssertEqual(sink.values.last, clearBlock)
    }

    func testTerminalProgressRateLimitsUpdatesByTimeAndWork() {
        let sink = ProgressTextSink()
        let clock = ProgressClock()
        let writer = TerminalScanProgressWriter(
            minimumItemDelta: 1,
            minimumUpdateInterval: 1,
            currentTime: { clock.value },
            sink: { sink.append($0) }
        )

        writer.update(progress(files: 0))
        clock.value = 0.5
        writer.update(progress(files: 1))
        clock.value = 1
        writer.update(progress(files: 2))
        writer.finish()

        XCTAssertEqual(sink.values.count, 3)
        XCTAssertTrue(sink.values[1].contains("Files   : 2"))
        XCTAssertTrue(sink.values[1].contains("Elapsed : 1.0 s"))
        XCTAssertEqual(sink.values.last, clearBlock)
    }

    func testSilentProgressWriterAcceptsRepeatedEvents() {
        let writer = SilentScanProgressWriter()
        let progress = ScannerProgress(
            currentPath: "/fixture",
            processedFiles: 1,
            processedFolders: 1,
            bytesScanned: 1,
            percentage: 100
        )

        for _ in 0..<100 {
            writer.update(progress)
        }
        writer.finish()
    }

    private var clearBlock: String {
        "\r\u{001B}[2K"
            + String(
                repeating: "\u{001B}[1A\r\u{001B}[2K",
                count: 4
            )
    }

    private func progress(files: UInt64) -> ScannerProgress {
        ScannerProgress(
            currentPath: "/fixture/\(files)",
            processedFiles: files,
            processedFolders: 0,
            bytesScanned: files,
            percentage: nil
        )
    }
}

private final class ProgressTextSink: @unchecked Sendable {
    private let lock = NSLock()
    private var storedValues: [String] = []

    var values: [String] {
        lock.lock()
        defer { lock.unlock() }
        return storedValues
    }

    func append(_ value: String) {
        lock.lock()
        storedValues.append(value)
        lock.unlock()
    }
}

private final class ProgressClock: @unchecked Sendable {
    private let lock = NSLock()
    private var storedValue: TimeInterval = 0

    var value: TimeInterval {
        get {
            lock.lock()
            defer { lock.unlock() }
            return storedValue
        }
        set {
            lock.lock()
            storedValue = newValue
            lock.unlock()
        }
    }
}
