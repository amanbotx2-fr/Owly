import Dispatch
import Foundation
import StorageCore
import XCTest

@testable import StorageCLI

final class ScanProgressWriterTests: XCTestCase {
    func testTerminalProgressRenderingIsDeterministicAndClearsAfterFinish() {
        let sink = ProgressTextSink()
        let writer = TerminalScanProgressWriter { sink.append($0) }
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
                "\r\u{001B}[2KScanning 0% · 0 files · 0 folders · 0 B",
                "\r\u{001B}[2KScanning working · 1 files · 0 folders · 2.0 KiB",
                "\r\u{001B}[2K",
            ]
        )
    }

    func testTerminalProgressWriterSerializesConcurrentUpdates() {
        let sink = ProgressTextSink()
        let writer = TerminalScanProgressWriter { sink.append($0) }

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
        XCTAssertEqual(sink.values.last, "\r\u{001B}[2K")
    }

    func testTerminalProgressCoalescesHighFrequencySnapshots() {
        let sink = ProgressTextSink()
        let writer = TerminalScanProgressWriter(
            minimumItemDelta: 100
        ) { sink.append($0) }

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
        XCTAssertTrue(sink.values[1].contains("100 files"))
        XCTAssertTrue(sink.values[2].contains("200 files"))
        XCTAssertEqual(sink.values.last, "\r\u{001B}[2K")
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
