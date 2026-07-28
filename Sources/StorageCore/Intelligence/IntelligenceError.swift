import Foundation

/// Strongly typed consistency failures produced during intelligence analysis.
public enum IntelligenceError: Error, Equatable, Sendable {
    /// More than one final resolution was supplied for one node.
    case duplicateResolution(nodeIdentifier: String)

    /// A final resolution references a node absent from the supplied tree.
    case missingTreeNode(nodeIdentifier: String, matchedPath: String)

    /// A resolution's matched path does not describe its indexed tree node.
    case inconsistentResolutionPath(
        nodeIdentifier: String,
        expectedPath: String,
        actualPath: String
    )
}

extension IntelligenceError: LocalizedError {
    /// A human-readable explanation of the intelligence failure.
    public var errorDescription: String? {
        switch self {
        case .duplicateResolution(let nodeIdentifier):
            "More than one rule resolution was supplied for node '\(nodeIdentifier)'."
        case .missingTreeNode(let nodeIdentifier, let matchedPath):
            "Resolved node '\(nodeIdentifier)' is missing from the tree at '\(matchedPath)'."
        case .inconsistentResolutionPath(let nodeIdentifier, let expectedPath, let actualPath):
            "Resolved node '\(nodeIdentifier)' expected path '\(expectedPath)' but received "
                + "'\(actualPath)'."
        }
    }
}
