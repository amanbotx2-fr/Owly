import StorageCore

/// Formats rule-authored risk using plain, user-facing caution levels.
struct RiskFormatter: Sendable {
    func title(for risk: RiskLevel?) -> String {
        switch risk {
        case .safe:
            "Low"
        case .review:
            "Medium"
        case .critical:
            "High"
        case nil:
            "Unknown"
        }
    }
}
