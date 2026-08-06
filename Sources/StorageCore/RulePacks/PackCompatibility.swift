/// The compatibility result for one validated Rule Pack manifest.
public enum PackCompatibilityStatus: String, Codable, CaseIterable, Hashable, Sendable {
    /// The current Owly release satisfies the pack's minimum version.
    case compatible

    /// The pack requires a newer Owly release.
    case incompatible
}

/// Performs deterministic semantic-version compatibility checks for Rule Packs.
public struct PackCompatibility: Sendable {
    /// Creates a compatibility checker.
    public init() {}

    /// Compares a pack's minimum Owly version with the current application version.
    ///
    /// Both inputs must be valid semantic versions. ``PackValidator`` validates their syntax
    /// before invoking this method.
    public func status(
        minimumOwlyVersion: String,
        currentOwlyVersion: String
    ) -> PackCompatibilityStatus? {
        guard
            let minimum = SemanticVersion(minimumOwlyVersion),
            let current = SemanticVersion(currentOwlyVersion)
        else {
            return nil
        }
        return current < minimum ? .incompatible : .compatible
    }

    func isValidSemanticVersion(_ value: String) -> Bool {
        SemanticVersion(value) != nil
    }
}

private struct SemanticVersion: Comparable {
    let major: Int
    let minor: Int
    let patch: Int
    let prerelease: [String]

    init?(_ value: String) {
        let buildParts = value.split(separator: "+", omittingEmptySubsequences: false)
        guard buildParts.count <= 2 else {
            return nil
        }
        let releaseParts = buildParts[0].split(separator: "-", omittingEmptySubsequences: false)
        guard releaseParts.count <= 2 else {
            return nil
        }
        let core = releaseParts[0].split(separator: ".", omittingEmptySubsequences: false)
        guard
            core.count == 3,
            let major = Self.number(core[0]),
            let minor = Self.number(core[1]),
            let patch = Self.number(core[2])
        else {
            return nil
        }
        if releaseParts.count == 2, releaseParts[1].isEmpty {
            return nil
        }
        let prerelease =
            releaseParts.count == 2
            ? releaseParts[1].split(separator: ".", omittingEmptySubsequences: false).map(
                String.init)
            : []
        let hasValidBuild = buildParts.dropFirst().allSatisfy { part in
            let identifiers = part.split(separator: ".", omittingEmptySubsequences: false)
            return !part.isEmpty && identifiers.allSatisfy(Self.isValidIdentifier)
        }
        guard prerelease.allSatisfy(Self.isValidIdentifier), hasValidBuild else {
            return nil
        }

        self.major = major
        self.minor = minor
        self.patch = patch
        self.prerelease = prerelease
    }

    static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        let leftCore = [lhs.major, lhs.minor, lhs.patch]
        let rightCore = [rhs.major, rhs.minor, rhs.patch]
        if leftCore != rightCore {
            return leftCore.lexicographicallyPrecedes(rightCore)
        }
        if lhs.prerelease.isEmpty || rhs.prerelease.isEmpty {
            return !lhs.prerelease.isEmpty && rhs.prerelease.isEmpty
        }
        for (left, right) in zip(lhs.prerelease, rhs.prerelease) where left != right {
            if let leftNumber = Int(left), let rightNumber = Int(right) {
                return leftNumber < rightNumber
            }
            if Int(left) != nil {
                return true
            }
            if Int(right) != nil {
                return false
            }
            return left < right
        }
        return lhs.prerelease.count < rhs.prerelease.count
    }

    private static func number(_ value: Substring) -> Int? {
        guard !value.isEmpty, value.allSatisfy(\.isNumber) else {
            return nil
        }
        guard value == "0" || value.first != "0" else {
            return nil
        }
        return Int(value)
    }

    private static func isValidIdentifier<S: StringProtocol>(_ value: S) -> Bool {
        guard
            !value.isEmpty,
            value.allSatisfy({ character in
                character.isASCII
                    && (character.isLetter || character.isNumber || character == "-")
            })
        else {
            return false
        }
        return Int(value) == nil || value == "0" || value.first != "0"
    }
}
