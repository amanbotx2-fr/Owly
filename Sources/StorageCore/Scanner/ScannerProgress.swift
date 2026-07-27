/// A point-in-time snapshot of a filesystem scan.
public struct ScannerProgress: Codable, Equatable, Hashable, Sendable {
    /// The filesystem path most recently processed.
    public let currentPath: String

    /// The number of files processed so far.
    public let processedFiles: UInt64

    /// The number of folders processed so far.
    public let processedFolders: UInt64

    /// The total logical file bytes processed so far.
    public let bytesScanned: UInt64

    /// Completion from zero through one hundred when it can be determined.
    ///
    /// A recursive scan does not know its total work in advance, so intermediate snapshots may
    /// contain `nil`. Initial and successful final snapshots contain `0` and `100`, respectively.
    public let percentage: Double?

    /// Creates a scan progress snapshot.
    public init(
        currentPath: String,
        processedFiles: UInt64,
        processedFolders: UInt64,
        bytesScanned: UInt64,
        percentage: Double?
    ) {
        self.currentPath = currentPath
        self.processedFiles = processedFiles
        self.processedFolders = processedFolders
        self.bytesScanned = bytesScanned
        self.percentage = percentage
    }
}

actor ScannerProgressReporter {
    private let handler: ScannerProgressHandler?
    private var processedFiles: UInt64 = 0
    private var processedFolders: UInt64 = 0
    private var bytesScanned: UInt64 = 0

    init(handler: ScannerProgressHandler?) {
        self.handler = handler
    }

    func begin(at path: String) {
        emit(path: path, percentage: 0)
    }

    func recordFile(at path: String, bytes: UInt64) {
        processedFiles = addingWithoutOverflow(processedFiles, 1)
        bytesScanned = addingWithoutOverflow(bytesScanned, bytes)
        emit(path: path, percentage: nil)
    }

    func recordFolder(at path: String) {
        processedFolders = addingWithoutOverflow(processedFolders, 1)
        emit(path: path, percentage: nil)
    }

    func finish(at path: String) {
        emit(path: path, percentage: 100)
    }

    private func emit(path: String, percentage: Double?) {
        handler?(
            ScannerProgress(
                currentPath: path,
                processedFiles: processedFiles,
                processedFolders: processedFolders,
                bytesScanned: bytesScanned,
                percentage: percentage
            )
        )
    }

    private func addingWithoutOverflow(_ first: UInt64, _ second: UInt64) -> UInt64 {
        let (sum, overflow) = first.addingReportingOverflow(second)
        return overflow ? UInt64.max : sum
    }
}
