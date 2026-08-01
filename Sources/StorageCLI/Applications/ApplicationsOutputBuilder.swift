import Foundation
import StorageCore

/// Selects deterministic list or detail output from an immutable attribution report.
struct ApplicationsOutputBuilder: Sendable {
    func build(
        from report: ApplicationAttributionReport,
        query: String?
    ) -> ApplicationsCommandOutput {
        let query = query?.trimmingCharacters(in: .whitespacesAndNewlines)
        let applications =
            query.map {
                matchingApplication($0, in: report.applications).map { [$0] } ?? []
            } ?? report.applications

        return ApplicationsCommandOutput(
            rootPath: report.rootPath,
            query: query,
            detectedApplications: report.applications.count,
            totalBytes: report.totalBytes,
            unattributedBytes: report.unattributedBytes,
            unattributedNodes: report.unattributedNodes,
            applications: applications
        )
    }

    private func matchingApplication(
        _ query: String,
        in applications: [ApplicationAttribution]
    ) -> ApplicationAttribution? {
        let query = normalized(query)
        return applications.enumerated().compactMap { index, application in
            match(
                application,
                normalizedQuery: query,
                stableIndex: index
            )
        }.min()?.application
    }

    private func match(
        _ application: ApplicationAttribution,
        normalizedQuery: String,
        stableIndex: Int
    ) -> ApplicationMatch? {
        let candidates = [application.id, application.name].map(normalized)
        let relevance: Int
        if candidates.contains(normalizedQuery) {
            relevance = 0
        } else if candidates.contains(where: { $0.hasPrefix(normalizedQuery) }) {
            relevance = 1
        } else if candidates.contains(where: { $0.contains(normalizedQuery) }) {
            relevance = 2
        } else {
            return nil
        }
        return ApplicationMatch(
            relevance: relevance,
            stableIndex: stableIndex,
            application: application
        )
    }

    private func normalized(_ value: String) -> String {
        value.lowercased(with: Locale(identifier: "en_US_POSIX"))
    }
}

private struct ApplicationMatch: Comparable {
    let relevance: Int
    let stableIndex: Int
    let application: ApplicationAttribution

    static func < (first: ApplicationMatch, second: ApplicationMatch) -> Bool {
        if first.relevance != second.relevance {
            return first.relevance < second.relevance
        }
        return first.stableIndex < second.stableIndex
    }
}
