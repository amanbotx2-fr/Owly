/// Deterministic, nonmutating ordering for scan nodes.
public struct TreeSorter: Sendable {
    /// A node property used as the primary sort key.
    public enum Criterion: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
        /// Sort by file or folder name.
        case name

        /// Sort by full path.
        case path

        /// Sort by the logical byte size already present in node metadata.
        case logicalSize
    }

    /// The direction applied to the primary sort key.
    public enum Direction: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
        /// Sort smaller or lexicographically earlier values first.
        case ascending

        /// Sort larger or lexicographically later values first.
        case descending
    }

    /// Creates a stateless tree sorter.
    public init() {}

    /// Returns a newly ordered array without changing the supplied nodes.
    ///
    /// Equal primary values are ordered by path, then by their original positions.
    public func sorted(
        _ nodes: [ScanNode],
        by criterion: Criterion,
        direction: Direction = .ascending
    ) -> [ScanNode] {
        nodes.enumerated().sorted { first, second in
            let comparison = primaryComparison(
                first.element,
                second.element,
                criterion: criterion
            )

            if comparison != 0 {
                return direction == .ascending ? comparison < 0 : comparison > 0
            }

            if first.element.path != second.element.path {
                return first.element.path < second.element.path
            }

            return first.offset < second.offset
        }.map(\.element)
    }

    private func primaryComparison(
        _ first: ScanNode,
        _ second: ScanNode,
        criterion: Criterion
    ) -> Int {
        switch criterion {
        case .name:
            comparison(first.name, second.name)
        case .path:
            comparison(first.path, second.path)
        case .logicalSize:
            comparison(logicalSize(of: first), logicalSize(of: second))
        }
    }

    private func logicalSize(of node: ScanNode) -> UInt64 {
        switch node.content {
        case .file(let metadata):
            metadata.sizeInBytes
        case .folder(let metadata):
            metadata.sizeInBytes
        }
    }

    private func comparison<Value: Comparable>(_ first: Value, _ second: Value) -> Int {
        if first < second {
            return -1
        }
        if first > second {
            return 1
        }
        return 0
    }
}
