/// A file or folder represented in a storage scan tree.
public struct ScanNode: Codable, Equatable, Hashable, Identifiable, Sendable {
    /// The metadata payload that determines whether a scan node is a file or folder.
    public enum Content: Codable, Equatable, Hashable, Sendable {
        /// The supported kinds of scan-node content.
        public enum Kind: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
            /// A file metadata payload.
            case file

            /// A folder metadata payload.
            case folder
        }

        /// Metadata for a file node.
        case file(FileMetadata)

        /// Metadata for a folder node.
        case folder(FolderMetadata)

        /// The discriminator used when serializing the content.
        public var kind: Kind {
            switch self {
            case .file:
                .file
            case .folder:
                .folder
            }
        }

        private enum CodingKeys: String, CodingKey {
            case kind
            case fileMetadata
            case folderMetadata
        }

        /// Decodes a tagged file or folder metadata payload.
        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)

            switch try container.decode(Kind.self, forKey: .kind) {
            case .file:
                self = .file(
                    try container.decode(FileMetadata.self, forKey: .fileMetadata)
                )
            case .folder:
                self = .folder(
                    try container.decode(FolderMetadata.self, forKey: .folderMetadata)
                )
            }
        }

        /// Encodes the content using a stable kind discriminator and metadata field.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(kind, forKey: .kind)

            switch self {
            case .file(let metadata):
                try container.encode(metadata, forKey: .fileMetadata)
            case .folder(let metadata):
                try container.encode(metadata, forKey: .folderMetadata)
            }
        }
    }

    /// The full filesystem path represented by the node.
    public let path: String

    /// The final path component displayed to a user.
    public let name: String

    /// The file or folder metadata carried by the node.
    public let content: Content

    /// The child nodes contained by a folder.
    public let children: [ScanNode]

    /// The path-based stable identity of the node within a scan.
    public var id: String {
        path
    }

    /// Creates a node in a storage scan tree.
    public init(
        path: String,
        name: String,
        content: Content,
        children: [ScanNode] = []
    ) {
        self.path = path
        self.name = name
        self.content = content
        self.children = children
    }
}
