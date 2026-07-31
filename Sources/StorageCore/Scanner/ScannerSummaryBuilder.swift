import Foundation

struct ScannerSummaryBuilder {
    func build(for root: ScanNode, rootURL: URL) throws -> StorageSummary {
        let fileSystemAttributes: [FileAttributeKey: Any]
        let capacityURL: URL

        switch root.content {
        case .file:
            capacityURL = rootURL.deletingLastPathComponent()
        case .folder:
            capacityURL = rootURL
        }

        do {
            fileSystemAttributes = try FileManager.default.attributesOfFileSystem(
                forPath: capacityURL.path
            )
        } catch {
            throw ScannerError.metadataFailure(
                for: rootURL.path,
                api: .attributesOfFileSystem,
                error: error
            )
        }

        let totalCapacity = size(from: fileSystemAttributes[.systemSize])
        let freeCapacity = size(from: fileSystemAttributes[.systemFreeSize])
        let usedCapacity = totalCapacity >= freeCapacity ? totalCapacity - freeCapacity : 0

        switch root.content {
        case .file(let metadata):
            return StorageSummary(
                totalCapacityInBytes: totalCapacity,
                usedCapacityInBytes: usedCapacity,
                freeCapacityInBytes: freeCapacity,
                scannedSizeInBytes: metadata.sizeInBytes,
                fileCount: 1,
                folderCount: 0
            )
        case .folder(let metadata):
            let (folderCount, overflow) = metadata.folderCount.addingReportingOverflow(1)
            guard !overflow else {
                throw ScannerError.arithmeticOverflow(path: root.path)
            }

            return StorageSummary(
                totalCapacityInBytes: totalCapacity,
                usedCapacityInBytes: usedCapacity,
                freeCapacityInBytes: freeCapacity,
                scannedSizeInBytes: metadata.sizeInBytes,
                fileCount: metadata.fileCount,
                folderCount: folderCount
            )
        }
    }

    private func size(from value: Any?) -> UInt64 {
        (value as? NSNumber)?.uint64Value ?? 0
    }
}
