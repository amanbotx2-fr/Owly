/// Immutable lookup indexes built from one scan-node hierarchy.
///
/// Full paths and node identifiers share one lookup table because `ScanNode` identity is
/// path-based. Name entries store identifiers rather than additional node copies.
public struct TreeIndex: Sendable {
    private let storage: TreeIndexStorage

    /// The number of uniquely identified nodes in the index.
    public var count: Int {
        storage.nodesByPath.count
    }

    /// Whether the index contains no nodes.
    public var isEmpty: Bool {
        storage.nodesByPath.isEmpty
    }

    init(root: ScanNode?) {
        storage = TreeIndexStorage(root: root)
    }

    /// Returns the node with an exact full-path match.
    public func node(atPath path: String) -> ScanNode? {
        storage.nodesByPath[path]
    }

    /// Returns the node with the specified path-based identifier.
    public func node(withID identifier: ScanNode.ID) -> ScanNode? {
        storage.nodesByPath[identifier]
    }

    /// Returns all nodes with an exact, case-sensitive name match.
    ///
    /// Results follow the tree's deterministic depth-first order.
    public func nodes(named name: String) -> [ScanNode] {
        storage.nodeIdentifiersByName[name, default: []].compactMap {
            storage.nodesByPath[$0]
        }
    }

    var rootIdentifier: ScanNode.ID? {
        storage.rootIdentifier
    }

    var nodesInDepthFirstOrder: [ScanNode] {
        nodes(withIdentifiers: storage.depthFirstIdentifiers)
    }

    func parentIdentifier(of identifier: ScanNode.ID) -> ScanNode.ID? {
        storage.parentIdentifierByIdentifier[identifier]
    }

    func childIdentifiers(of identifier: ScanNode.ID) -> [ScanNode.ID] {
        storage.childIdentifiersByIdentifier[identifier, default: []]
    }

    func nodes(withIdentifiers identifiers: [ScanNode.ID]) -> [ScanNode] {
        identifiers.compactMap { storage.nodesByPath[$0] }
    }
}

private final class TreeIndexStorage: Sendable {
    let rootIdentifier: ScanNode.ID?
    let nodesByPath: [String: ScanNode]
    let nodeIdentifiersByName: [String: [ScanNode.ID]]
    let parentIdentifierByIdentifier: [ScanNode.ID: ScanNode.ID]
    let childIdentifiersByIdentifier: [ScanNode.ID: [ScanNode.ID]]
    let depthFirstIdentifiers: [ScanNode.ID]

    init(root: ScanNode?) {
        guard let root else {
            rootIdentifier = nil
            nodesByPath = [:]
            nodeIdentifiersByName = [:]
            parentIdentifierByIdentifier = [:]
            childIdentifiersByIdentifier = [:]
            depthFirstIdentifiers = []
            return
        }

        let sorter = TreeSorter()
        var indexedNodes: [String: ScanNode] = [:]
        var identifiersByName: [String: [ScanNode.ID]] = [:]
        var parentIdentifiers: [ScanNode.ID: ScanNode.ID] = [:]
        var candidateChildIdentifiers: [ScanNode.ID: [ScanNode.ID]] = [:]
        var depthFirstIdentifiers: [ScanNode.ID] = []
        var stack: [(node: ScanNode, parentIdentifier: ScanNode.ID?)] = [(root, nil)]

        while let entry = stack.popLast() {
            let node = entry.node
            guard indexedNodes[node.id] == nil else {
                continue
            }

            indexedNodes[node.id] = node
            identifiersByName[node.name, default: []].append(node.id)
            depthFirstIdentifiers.append(node.id)

            if let parentIdentifier = entry.parentIdentifier {
                parentIdentifiers[node.id] = parentIdentifier
            }

            let sortedChildren = sorter.sorted(node.children, by: .path)
            candidateChildIdentifiers[node.id] = sortedChildren.map(\.id)

            for child in sortedChildren.reversed() {
                stack.append((child, node.id))
            }
        }

        var childIdentifiers: [ScanNode.ID: [ScanNode.ID]] = [:]
        for (parentIdentifier, candidates) in candidateChildIdentifiers {
            var seenIdentifiers: Set<ScanNode.ID> = []
            childIdentifiers[parentIdentifier] = candidates.filter { identifier in
                guard seenIdentifiers.insert(identifier).inserted else {
                    return false
                }
                return parentIdentifiers[identifier] == parentIdentifier
            }
        }

        rootIdentifier = root.id
        nodesByPath = indexedNodes
        nodeIdentifiersByName = identifiersByName
        parentIdentifierByIdentifier = parentIdentifiers
        childIdentifiersByIdentifier = childIdentifiers
        self.depthFirstIdentifiers = depthFirstIdentifiers
    }
}
