/// Validates decoded rule files, metadata, patterns, and collection-wide uniqueness.
public struct RuleValidator: Sendable {
    private let fieldValidator: RuleFieldValidator

    /// Creates a rule validator using the active schema and path-pattern policies.
    public init() {
        fieldValidator = RuleFieldValidator()
    }

    /// Validates one decoded rule file.
    public func validate(_ ruleFile: RuleFile) throws {
        _ = try validateAndParse([ruleFile])
    }

    /// Validates decoded rule files and their collection-wide constraints.
    public func validate(_ ruleFiles: [RuleFile]) throws {
        _ = try validateAndParse(ruleFiles)
    }

    /// Collects deterministic diagnostics for already decoded rule files.
    ///
    /// Unlike ``validate(_:)``, this API does not stop at the first invalid document.
    public func validationReport(for ruleFiles: [RuleFile]) -> RuleValidationReport {
        let failures = validationFailures(in: ruleFiles)
        let failedIndexes = Set(failures.map(\.ruleIndex))

        return RuleValidationReport(
            discoveredFileCount: ruleFiles.count,
            decodedRuleCount: ruleFiles.count,
            validRuleCount: ruleFiles.count - failedIndexes.count,
            diagnostics: failures.map { failure in
                RuleDiagnostic(
                    reason: failure.reason,
                    ruleIdentifier: ruleFiles[failure.ruleIndex].id
                )
            }
        )
    }

    func validateAndParse(_ ruleFiles: [RuleFile]) throws -> [ValidatedRuleFile] {
        var ruleIDs: Set<String> = []
        var pathPatternOwners: [String: String] = [:]
        var validatedRules: [ValidatedRuleFile] = []

        ruleIDs.reserveCapacity(ruleFiles.count)
        validatedRules.reserveCapacity(ruleFiles.count)

        for ruleFile in ruleFiles {
            let parsedPatterns = try fieldValidator.validateAndParse(ruleFile)

            guard ruleIDs.insert(ruleFile.id).inserted else {
                throw RuleError.duplicateRuleID(ruleFile.id)
            }

            for pattern in ruleFile.pathPatterns {
                guard pathPatternOwners.updateValue(ruleFile.id, forKey: pattern) == nil else {
                    throw RuleError.duplicatePathPattern(
                        pattern: pattern,
                        ruleID: ruleFile.id
                    )
                }
            }

            validatedRules.append(
                ValidatedRuleFile(
                    ruleFile: ruleFile,
                    parsedPatterns: parsedPatterns
                )
            )
        }

        return validatedRules
    }

    func validationFailures(in ruleFiles: [RuleFile]) -> [RuleValidationFailure] {
        var failures: [RuleValidationFailure] = []
        var ruleIDOwners: [String: Int] = [:]
        var pathPatternOwners: [String: Int] = [:]

        for (index, ruleFile) in ruleFiles.enumerated() {
            if let reason = validationReason(for: ruleFile) {
                failures.append(
                    RuleValidationFailure(ruleIndex: index, reason: reason)
                )
            }

            if ruleIDOwners.updateValue(index, forKey: ruleFile.id) != nil {
                failures.append(
                    RuleValidationFailure(
                        ruleIndex: index,
                        reason: .loading(.duplicateRuleID(ruleFile.id))
                    )
                )
            }

            for pattern in ruleFile.pathPatterns {
                guard pathPatternOwners.updateValue(index, forKey: pattern) != nil else {
                    continue
                }
                failures.append(
                    RuleValidationFailure(
                        ruleIndex: index,
                        reason: .loading(
                            .duplicatePathPattern(
                                pattern: pattern,
                                ruleID: ruleFile.id
                            )
                        )
                    )
                )
            }
        }

        return failures
    }

    private func validationReason(for ruleFile: RuleFile) -> RuleDiagnosticReason? {
        do {
            _ = try fieldValidator.validateAndParse(ruleFile)
            return nil
        } catch let issue as RuleValidationIssue {
            return .validation(issue)
        } catch let error as RuleError {
            return .loading(error)
        } catch {
            return .loading(.malformedJSON(source: "<decoded-rule>"))
        }
    }
}

struct ValidatedRuleFile {
    let ruleFile: RuleFile
    let parsedPatterns: [PathPattern]
}

struct RuleValidationFailure {
    let ruleIndex: Int
    let reason: RuleDiagnosticReason
}
