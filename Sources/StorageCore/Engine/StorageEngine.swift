import Foundation

/// The high-level immutable output of one complete storage analysis.
public struct StorageAnalysis: Codable, Equatable, Hashable, Sendable {
    /// Raw filesystem discovery and capacity information.
    public let scanResult: ScanResult

    /// Structured intelligence derived from the scan and final rule resolutions.
    public let intelligenceResult: IntelligenceResult

    /// Creates a complete façade result.
    public init(
        scanResult: ScanResult,
        intelligenceResult: IntelligenceResult
    ) {
        self.scanResult = scanResult
        self.intelligenceResult = intelligenceResult
    }
}

/// A high-level façade over Owly's scanner, tree, rule, and intelligence layers.
///
/// Frontends use this type instead of coordinating individual StorageCore components. The façade
/// preserves each layer's existing responsibility and performs no cleanup or presentation work.
public struct StorageEngine: Sendable {
    /// The immutable configuration used by this façade.
    public let configuration: StorageEngineConfiguration

    private let scanner: any FileSystemScannerProtocol
    private let ruleLoader: RuleLoader
    private let ruleCompiler: RuleCompiler
    private let ruleResolver: RuleResolver
    private let conflictResolver: RuleConflictResolver
    private let resultIdentifier: @Sendable () -> UUID
    private let currentDate: @Sendable () -> Date
    private let homeDirectoryPath: String

    /// Creates a production façade backed by the native filesystem scanner.
    public init(
        configuration: StorageEngineConfiguration = StorageEngineConfiguration()
    ) {
        self.init(
            configuration: configuration,
            scanner: FileSystemScanner()
        )
    }

    init(
        configuration: StorageEngineConfiguration,
        scanner: any FileSystemScannerProtocol,
        ruleLoader: RuleLoader = RuleLoader(),
        ruleCompiler: RuleCompiler = RuleCompiler(),
        ruleResolver: RuleResolver = RuleResolver(),
        conflictResolver: RuleConflictResolver = RuleConflictResolver(),
        resultIdentifier: @escaping @Sendable () -> UUID = { UUID() },
        currentDate: @escaping @Sendable () -> Date = { Date() },
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) {
        self.configuration = configuration
        self.scanner = scanner
        self.ruleLoader = ruleLoader
        self.ruleCompiler = ruleCompiler
        self.ruleResolver = ruleResolver
        self.conflictResolver = conflictResolver
        self.resultIdentifier = resultIdentifier
        self.currentDate = currentDate
        homeDirectoryPath = homeDirectory.standardizedFileURL.path
    }

    /// Scans and analyzes one filesystem path through the complete deterministic engine pipeline.
    ///
    /// - Parameters:
    ///   - path: A file URL identifying the analysis root.
    ///   - cancellation: A cooperative scanner cancellation token.
    ///   - progress: An optional scanner progress callback.
    /// - Returns: The scan result and its derived structured intelligence.
    /// - Throws: ``StorageEngineError`` when an orchestration stage fails.
    public func analyze(
        path: URL,
        cancellation: ScannerCancellation = ScannerCancellation(),
        progress: ScannerProgressHandler? = nil
    ) async throws -> StorageAnalysis {
        let scanResult = try await scan(
            path: path,
            cancellation: cancellation,
            progress: progress
        )
        let tree = Tree(root: scanResult.root)
        let compiledRules = try loadCompiledRules()
        let matches = ruleResolver.resolve(
            tree: tree,
            rules: compiledRules,
            additionalCandidatePath: homeRelativePath
        )
        let resolutions = try resolve(
            matches: matches,
            rules: compiledRules
        )
        let intelligenceResult = try generateIntelligence(
            tree: tree,
            resolutions: resolutions,
            scanResultID: scanResult.id
        )

        return StorageAnalysis(
            scanResult: scanResult,
            intelligenceResult: intelligenceResult
        )
    }

    private func scan(
        path: URL,
        cancellation: ScannerCancellation,
        progress: ScannerProgressHandler?
    ) async throws -> ScanResult {
        do {
            return try await scanner.scan(
                at: path,
                configuration: configuration.scannerConfiguration,
                cancellation: cancellation,
                progress: progress
            )
        } catch let error as ScannerError {
            throw StorageEngineError.scanner(error)
        } catch {
            throw StorageEngineError.unexpected(stage: .scanning)
        }
    }

    private func loadCompiledRules() throws -> [CompiledRule] {
        switch configuration.ruleSource {
        case .bundled:
            do {
                return try ruleLoader.loadBundledRegistry().compiledRules
            } catch let error as RuleError {
                throw StorageEngineError.ruleLoading(error)
            } catch {
                throw StorageEngineError.unexpected(stage: .ruleLoading)
            }
        case .provided(let rules):
            return try compile(rules)
        }
    }

    private func compile(_ rules: [Rule]) throws -> [CompiledRule] {
        do {
            return try ruleCompiler.compile(rules)
        } catch let error as RuleResolverError {
            throw StorageEngineError.ruleCompilation(error)
        } catch {
            throw StorageEngineError.unexpected(stage: .ruleCompilation)
        }
    }

    private func resolve(
        matches: [RuleMatch],
        rules: [CompiledRule]
    ) throws -> [RuleResolution] {
        do {
            return try conflictResolver.resolve(
                matches: matches,
                rules: rules
            )
        } catch let error as RuleConflictResolverError {
            throw StorageEngineError.ruleResolution(error)
        } catch {
            throw StorageEngineError.unexpected(stage: .ruleResolution)
        }
    }

    private func homeRelativePath(for path: String) -> String? {
        guard path != homeDirectoryPath else {
            return "~"
        }

        let homePrefix = homeDirectoryPath + "/"
        guard path.hasPrefix(homePrefix) else {
            return nil
        }
        return "~/" + path.dropFirst(homePrefix.count)
    }

    private func generateIntelligence(
        tree: Tree,
        resolutions: [RuleResolution],
        scanResultID: UUID
    ) throws -> IntelligenceResult {
        let engine = IntelligenceEngine(
            resultID: resultIdentifier(),
            scanResultID: scanResultID,
            generatedAt: currentDate()
        )

        do {
            return try engine.analyze(
                tree: tree,
                resolutions: resolutions
            )
        } catch let error as IntelligenceError {
            throw StorageEngineError.intelligence(error)
        } catch {
            throw StorageEngineError.unexpected(stage: .intelligence)
        }
    }
}
