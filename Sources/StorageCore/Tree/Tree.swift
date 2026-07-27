/// A read-only navigation and query layer over an existing scan-node hierarchy.
///
/// A tree never discovers filesystem entries or changes the wrapped nodes. Its indexes are built
/// once during initialization and shared by its navigation, traversal, and search components.
public struct Tree: Sendable {
    /// The root node supplied when the tree was created, or `nil` for an empty tree.
    public let root: ScanNode?

    /// The immutable lookup indexes for the tree.
    public let index: TreeIndex

    /// Navigation operations for relationships between indexed nodes.
    public let navigator: TreeNavigator

    /// Deterministic depth-first and breadth-first traversal operations.
    public let traversal: TreeTraversal

    /// Exact and partial search operations.
    public let search: TreeSearch

    /// Deterministic nonmutating node sorting operations.
    public let sorter: TreeSorter

    /// The number of uniquely identified nodes in the tree.
    public var count: Int {
        index.count
    }

    /// Whether the tree contains no nodes.
    public var isEmpty: Bool {
        index.isEmpty
    }

    /// Creates a tree around an existing scan-node hierarchy.
    ///
    /// Pass `nil`, or omit the argument, to create an empty tree.
    public init(root: ScanNode? = nil) {
        let index = TreeIndex(root: root)

        self.root = root
        self.index = index
        navigator = TreeNavigator(index: index)
        traversal = TreeTraversal(index: index)
        search = TreeSearch(index: index)
        sorter = TreeSorter()
    }
}
