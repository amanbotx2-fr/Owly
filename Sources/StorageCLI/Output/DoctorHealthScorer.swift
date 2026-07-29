struct DoctorHealthAssessment: Equatable, Sendable {
    let status: DoctorHealthStatus
    let score: DoctorHealthScoreOutput
}

/// Applies Doctor's documented version-one health policy to aggregate analysis values.
struct DoctorHealthScorer: Sendable {
    private let baseScore = 100

    func assess(
        storage: DoctorStorageOutput,
        risks: DoctorRiskSummaryOutput,
        recommendations: DoctorRecommendationSummaryOutput,
        confidence: DoctorConfidenceSummaryOutput
    ) -> DoctorHealthAssessment {
        let penalties = DoctorHealthPenaltyOutput(
            criticalRisk: min(Int(min(risks.critical, 2)) * 20, 40),
            reviewRequired: min(Int(min(recommendations.requiresReview, 5)) * 3, 15),
            unknownOwnership: ratioPenalty(storage.unknownPercent),
            lowConfidence: ratioPenalty(confidence.lowPercent),
            recoverableStorage: recoverablePenalty(storage.recoverablePercent),
            diskFullness: diskFullnessPenalty(storage.volumeUsedPercent)
        )
        let value = min(100, max(0, baseScore - penalties.total))
        let isCriticalCondition =
            risks.critical > 0
            || (storage.volumeUsedPercent ?? 0) >= 95

        let status: DoctorHealthStatus
        if isCriticalCondition || value < 50 {
            status = .critical
        } else if value < 80 {
            status = .needsAttention
        } else {
            status = .healthy
        }

        return DoctorHealthAssessment(
            status: status,
            score: DoctorHealthScoreOutput(
                base: baseScore,
                value: value,
                penalties: penalties
            )
        )
    }

    private func ratioPenalty(_ percent: Double) -> Int {
        if percent <= 0 {
            return 0
        }
        if percent <= 25 {
            return 5
        }
        if percent <= 50 {
            return 10
        }
        return 15
    }

    private func recoverablePenalty(_ percent: Double) -> Int {
        if percent < 10 {
            return 0
        }
        if percent < 25 {
            return 5
        }
        if percent < 50 {
            return 10
        }
        return 15
    }

    private func diskFullnessPenalty(_ percent: Double?) -> Int {
        guard let percent else {
            return 0
        }
        if percent < 80 {
            return 0
        }
        if percent < 90 {
            return 5
        }
        if percent < 95 {
            return 15
        }
        return 30
    }
}
