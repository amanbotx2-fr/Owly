/// Formats rule-authored confidence as a whole percentage.
struct ConfidenceFormatter: Sendable {
    func title(for confidence: Double?) -> String {
        guard let confidence, confidence.isFinite else {
            return "Unknown"
        }

        let boundedConfidence = min(1, max(0, confidence))
        return "\(Int((boundedConfidence * 100).rounded()))%"
    }
}
