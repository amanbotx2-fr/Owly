import Foundation

/// The high-level immutable output of one complete storage analysis.
public struct StorageAnalysis: Codable, Equatable, Hashable, Sendable {
    /// Raw filesystem discovery and capacity information.
    public let scanResult: ScanResult

    /// Structured intelligence derived from the scan and final rule resolutions.
    public let intelligenceResult: IntelligenceResult

    /// Custom rule startup details, present only when custom rule activity occurred.
    public let ruleRuntimeReport: RuleRuntimeReport?

    /// Creates a complete façade result.
    public init(
        scanResult: ScanResult,
        intelligenceResult: IntelligenceResult,
        ruleRuntimeReport: RuleRuntimeReport? = nil
    ) {
        self.scanResult = scanResult
        self.intelligenceResult = intelligenceResult
        self.ruleRuntimeReport = ruleRuntimeReport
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
    private let ruleResolver: RuleResolver
    private let conflictResolver: RuleConflictResolver
    private let resultIdentifier: @Sendable () -> UUID
    private let currentDate: @Sendable () -> Date
    private let homeDirectoryPath: String
    private let ruleRuntimeResult: Result<RuleRuntime, StorageEngineError>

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
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        customRulesDirectory: URL? = nil
    ) {
        self.configuration = configuration
        self.scanner = scanner
        self.ruleResolver = ruleResolver
        self.conflictResolver = conflictResolver
        self.resultIdentifier = resultIdentifier
        self.currentDate = currentDate
        homeDirectoryPath = homeDirectory.standardizedFileURL.path
        let customDirectory =
            customRulesDirectory
            ?? CustomRuleLoader.defaultDirectory(homeDirectory: homeDirectory)
        ruleRuntimeResult = Self.prepareRuleRuntime(
            configuration: configuration,
            ruleLoader: ruleLoader,
            ruleCompiler: ruleCompiler,
            customRulesDirectory: customDirectory
        )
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
        let runtime = try ruleRuntimeResult.get()
        let compiledRules = runtime.registry.compiledRules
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
            intelligenceResult: intelligenceResult,
            ruleRuntimeReport: runtime.report.hasCustomActivity ? runtime.report : nil
        )
    }

    /// Returns immutable startup statistics for the active rule registry.
    public func ruleRuntimeReport() throws -> RuleRuntimeReport {
        try ruleRuntimeResult.get().report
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

    private static func prepareRuleRuntime(
        configuration: StorageEngineConfiguration,
        ruleLoader: RuleLoader,
        ruleCompiler: RuleCompiler,
        customRulesDirectory: URL
    ) -> Result<RuleRuntime, StorageEngineError> {
        switch configuration.ruleSource {
        case .bundled:
            do {
                let builtInRegistry = try ruleLoader.loadBundledRegistry()
                return .success(
                    CustomRuleLoader().load(
                        builtInRegistry: builtInRegistry,
                        from: customRulesDirectory
                    )
                )
            } catch let error as RuleError {
                return .failure(.ruleLoading(error))
            } catch {
                return .failure(.unexpected(stage: .ruleLoading))
            }
        case .provided(let rules):
            do {
                let compiledRules = try ruleCompiler.compile(rules)
                let registry = try RuleRegistry(compiledRules: compiledRules)
                return .success(
                    RuleRuntime(
                        registry: registry,
                        report: RuleRuntimeReport(
                            builtInRuleCount: registry.count,
                            customRuleCount: 0,
                            overrideCount: 0,
                            disabledCount: 0,
                            loadedFiles: [],
                            diagnostics: [],
                            customRuleDirectory: customRulesDirectory.path
                        )
                    )
                )
            } catch let error as RuleResolverError {
                return .failure(.ruleCompilation(error))
            } catch {
                return .failure(.unexpected(stage: .ruleCompilation))
            }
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
