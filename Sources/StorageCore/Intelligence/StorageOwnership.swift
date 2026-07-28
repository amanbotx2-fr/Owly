/// Immutable ownership metadata assigned to an understood storage node.
public struct StorageOwnership: Codable, Equatable, Hashable, Sendable {
    /// The application or technology associated with the storage.
    public let application: String

    /// The organization, project, or application declared as the storage owner.
    public let owner: String

    init(resolution: RuleResolution) {
        application = resolution.ruleMetadata.application
        owner = resolution.ruleMetadata.owner
    }
}
