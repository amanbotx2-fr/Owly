import StorageCore

/// Formats existing recommendation outcomes without changing their policy.
struct RecommendationFormatter: Sendable {
    func title(
        for recommendation: IntelligenceRecommendation.Kind?
    ) -> String {
        switch recommendation {
        case .safeToClean:
            "Safe to Clean"
        case .review, .requiresManualVerification:
            "Review Before Cleaning"
        case .keep, .systemManaged:
            "Keep"
        case nil:
            "No Recommendation"
        }
    }
}
