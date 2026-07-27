/// Exact and partial searches over an indexed scan-node tree.
public struct TreeSearch: Sendable {
    private let index: TreeIndex

    init(index: TreeIndex) {
        self.index = index
    }

    /// Returns the node whose full path exactly matches the supplied path.
    public func node(matchingExactPath path: String) -> ScanNode? {
        index.node(atPath: path)
    }

    /// Returns nodes whose full paths contain a nonempty fragment.
    ///
    /// Matching is case-insensitive by default. Results follow deterministic depth-first order.
    public func nodes(
        matchingPartialPath fragment: String,
        caseSensitive: Bool = false
    ) -> [ScanNode] {
        matchingNodes(
            fragment: fragment,
            caseSensitive: caseSensitive,
            value: \.path
        )
    }

    /// Returns all nodes whose names exactly match the supplied case-sensitive name.
    public func nodes(matchingExactName name: String) -> [ScanNode] {
        index.nodes(named: name)
    }

    /// Returns nodes whose names contain a nonempty fragment.
    ///
    /// Matching is case-insensitive by default. Results follow deterministic depth-first order.
    public func nodes(
        matchingPartialName fragment: String,
        caseSensitive: Bool = false
    ) -> [ScanNode] {
        matchingNodes(
            fragment: fragment,
            caseSensitive: caseSensitive,
            value: \.name
        )
    }

    private func matchingNodes(
        fragment: String,
        caseSensitive: Bool,
        value: KeyPath<ScanNode, String>
    ) -> [ScanNode] {
        guard !fragment.isEmpty else {
            return []
        }

        let query = caseSensitive ? fragment : fragment.lowercased()
        return index.nodesInDepthFirstOrder.filter { node in
            let candidate = caseSensitive ? node[keyPath: value] : node[keyPath: value].lowercased()
            return candidate.contains(query)
        }
    }
}
