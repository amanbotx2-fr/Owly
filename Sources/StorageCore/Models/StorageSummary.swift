/// Capacity and item-count totals associated with a storage scan.
public struct StorageSummary: Codable, Equatable, Hashable, Sendable {
    /// The total capacity of the scanned volume in bytes.
    public let totalCapacityInBytes: UInt64

    /// The used capacity of the scanned volume in bytes.
    public let usedCapacityInBytes: UInt64

    /// The free capacity of the scanned volume in bytes.
    public let freeCapacityInBytes: UInt64

    /// The total size represented by the scan tree in bytes.
    public let scannedSizeInBytes: UInt64

    /// The number of files represented by the scan.
    public let fileCount: UInt64

    /// The number of folders represented by the scan.
    public let folderCount: UInt64

    /// Creates a storage summary.
    public init(
        totalCapacityInBytes: UInt64,
        usedCapacityInBytes: UInt64,
        freeCapacityInBytes: UInt64,
        scannedSizeInBytes: UInt64,
        fileCount: UInt64,
        folderCount: UInt64
    ) {
        self.totalCapacityInBytes = totalCapacityInBytes
        self.usedCapacityInBytes = usedCapacityInBytes
        self.freeCapacityInBytes = freeCapacityInBytes
        self.scannedSizeInBytes = scannedSizeInBytes
        self.fileCount = fileCount
        self.folderCount = folderCount
    }
}
