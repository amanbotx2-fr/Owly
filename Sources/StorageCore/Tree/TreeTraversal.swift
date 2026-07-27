/// Deterministic traversal operations over an indexed scan-node tree.
public struct TreeTraversal: Sendable {
    private let index: TreeIndex

    init(index: TreeIndex) {
        self.index = index
    }

    /// Returns every node in pre-order depth-first traversal.
    ///
    /// Siblings are visited in deterministic path order.
    public func depthFirst() -> [ScanNode] {
        index.nodesInDepthFirstOrder
    }

    /// Returns a node and its subtree in pre-order depth-first traversal.
    ///
    /// An empty array is returned for a node that does not belong to the indexed tree.
    public func depthFirst(from node: ScanNode) -> [ScanNode] {
        guard index.node(withID: node.id) != nil else {
            return []
        }

        var nodes: [ScanNode] = []
        var stack = [node.id]

        while let identifier = stack.popLast() {
            guard let indexedNode = index.node(withID: identifier) else {
                continue
            }

            nodes.append(indexedNode)
            stack.append(contentsOf: index.childIdentifiers(of: identifier).reversed())
        }

        return nodes
    }

    /// Returns every node in breadth-first traversal.
    ///
    /// Siblings are visited in deterministic path order.
    public func breadthFirst() -> [ScanNode] {
        guard let rootIdentifier = index.rootIdentifier else {
            return []
        }
        return breadthFirst(from: rootIdentifier)
    }

    /// Returns a node and its subtree in breadth-first traversal.
    ///
    /// An empty array is returned for a node that does not belong to the indexed tree.
    public func breadthFirst(from node: ScanNode) -> [ScanNode] {
        guard index.node(withID: node.id) != nil else {
            return []
        }
        return breadthFirst(from: node.id)
    }

    private func breadthFirst(from rootIdentifier: ScanNode.ID) -> [ScanNode] {
        var nodes: [ScanNode] = []
        var identifiers = [rootIdentifier]
        var currentIndex = 0

        while currentIndex < identifiers.count {
            let identifier = identifiers[currentIndex]
            currentIndex += 1

            guard let node = index.node(withID: identifier) else {
                continue
            }

            nodes.append(node)
            identifiers.append(contentsOf: index.childIdentifiers(of: identifier))
        }

        return nodes
    }
}
