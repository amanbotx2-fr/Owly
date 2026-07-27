/// Read-only relationship queries for an indexed scan-node tree.
public struct TreeNavigator: Sendable {
    private let index: TreeIndex

    init(index: TreeIndex) {
        self.index = index
    }

    /// Returns the indexed parent of a node, or `nil` for the root or an unknown node.
    public func parent(of node: ScanNode) -> ScanNode? {
        guard let identifier = index.parentIdentifier(of: node.id) else {
            return nil
        }
        return index.node(withID: identifier)
    }

    /// Returns a node's indexed children in deterministic path order.
    ///
    /// An empty array is returned when the node is unknown or has no children.
    public func children(of node: ScanNode) -> [ScanNode] {
        guard index.node(withID: node.id) != nil else {
            return []
        }
        return index.nodes(withIdentifiers: index.childIdentifiers(of: node.id))
    }

    /// Returns a node's ancestors from the root through its immediate parent.
    ///
    /// An empty array is returned for the root or an unknown node.
    public func ancestors(of node: ScanNode) -> [ScanNode] {
        guard index.node(withID: node.id) != nil else {
            return []
        }

        var identifiers: [ScanNode.ID] = []
        var currentIdentifier = index.parentIdentifier(of: node.id)

        while let identifier = currentIdentifier {
            identifiers.append(identifier)
            currentIdentifier = index.parentIdentifier(of: identifier)
        }

        return index.nodes(withIdentifiers: identifiers.reversed())
    }

    /// Returns all descendants in deterministic depth-first order, excluding the node itself.
    ///
    /// An empty array is returned when the node is unknown or has no descendants.
    public func descendants(of node: ScanNode) -> [ScanNode] {
        Array(TreeTraversal(index: index).depthFirst(from: node).dropFirst())
    }
}
