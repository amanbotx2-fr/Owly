import Foundation

@testable import StorageCore

enum TreeFixtures {
    static let depthFirstPaths = [
        "/root",
        "/root/alpha",
        "/root/alpha/deep",
        "/root/alpha/deep/leaf.bin",
        "/root/alpha/nested.txt",
        "/root/alpha/shared.log",
        "/root/beta.txt",
        "/root/shared.log",
        "/root/zeta.log",
    ]

    static let breadthFirstPaths = [
        "/root",
        "/root/alpha",
        "/root/beta.txt",
        "/root/shared.log",
        "/root/zeta.log",
        "/root/alpha/deep",
        "/root/alpha/nested.txt",
        "/root/alpha/shared.log",
        "/root/alpha/deep/leaf.bin",
    ]

    static func sampleRoot() -> ScanNode {
        let leaf = file(
            path: "/root/alpha/deep/leaf.bin",
            name: "leaf.bin",
            size: 10
        )
        let deep = folder(
            path: "/root/alpha/deep",
            name: "deep",
            size: 10,
            children: [leaf]
        )
        let nested = file(
            path: "/root/alpha/nested.txt",
            name: "nested.txt",
            size: 5
        )
        let nestedShared = file(
            path: "/root/alpha/shared.log",
            name: "shared.log",
            size: 10
        )
        let alpha = folder(
            path: "/root/alpha",
            name: "alpha",
            size: 25,
            children: [nestedShared, nested, deep]
        )
        let beta = file(path: "/root/beta.txt", name: "beta.txt", size: 20)
        let rootShared = file(path: "/root/shared.log", name: "shared.log", size: 10)
        let zeta = file(path: "/root/zeta.log", name: "zeta.log", size: 30)

        return folder(
            path: "/root",
            name: "root",
            size: 85,
            children: [zeta, rootShared, beta, alpha]
        )
    }

    static func file(path: String, name: String, size: UInt64) -> ScanNode {
        ScanNode(
            path: path,
            name: name,
            content: .file(FileMetadata(sizeInBytes: size))
        )
    }

    static func folder(
        path: String,
        name: String,
        size: UInt64,
        children: [ScanNode]
    ) -> ScanNode {
        ScanNode(
            path: path,
            name: name,
            content: .folder(
                FolderMetadata(
                    sizeInBytes: size,
                    fileCount: 0,
                    folderCount: 0
                )
            ),
            children: children
        )
    }

    static func deepRoot(depth: Int) -> (root: ScanNode, leaf: ScanNode) {
        let leaf = file(
            path: "/deep/\(depth)",
            name: "leaf",
            size: 1
        )
        var current = leaf

        guard depth > 0 else {
            return (leaf, leaf)
        }

        for level in stride(from: depth - 1, through: 0, by: -1) {
            current = folder(
                path: "/deep/\(level)",
                name: "level-\(level)",
                size: 1,
                children: [current]
            )
        }

        return (current, leaf)
    }

    static func largeRoot(folderCount: Int, filesPerFolder: Int) -> ScanNode {
        var folders: [ScanNode] = []

        for folderIndex in (0..<folderCount).reversed() {
            let folderName = String(format: "folder-%03d", folderIndex)
            var files: [ScanNode] = []

            for fileIndex in (0..<filesPerFolder).reversed() {
                let fileName = String(format: "file-%03d-%03d.dat", folderIndex, fileIndex)
                files.append(
                    file(
                        path: "/large/\(folderName)/\(fileName)",
                        name: fileName,
                        size: 1
                    )
                )
            }

            folders.append(
                folder(
                    path: "/large/\(folderName)",
                    name: folderName,
                    size: UInt64(filesPerFolder),
                    children: files
                )
            )
        }

        return folder(
            path: "/large",
            name: "large",
            size: UInt64(folderCount * filesPerFolder),
            children: folders
        )
    }
}
