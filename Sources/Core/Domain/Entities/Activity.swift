import Foundation

enum ActivityType: String, CaseIterable, Identifiable, Sendable {
    case skiing = "skiing"
    case surfing = "surfing"
    case outdoorSightseeing = "outdoor_sightseeing"
    case indoorSightseeing = "indoor_sightseeing"

    var id: String { rawValue }

    var localizedKey: String {
        switch self {
        case .skiing: return "activity_skiing"
        case .surfing: return "activity_surfing"
        case .outdoorSightseeing: return "activity_outdoor_sightseeing"
        case .indoorSightseeing: return "activity_indoor_sightseeing"
        }
    }

    var systemIconName: String {
        switch self {
        case .skiing: return "snowflake"
        case .surfing: return "water.waves"
        case .outdoorSightseeing: return "sun.max.fill"
        case .indoorSightseeing: return "building.columns.fill"
        }
    }
}

struct ActivityRanking: Identifiable, Equatable, Sendable {
    let id: UUID
    let activity: ActivityType
    let score: Double
    let rank: Int
    let bestDays: [DailyForecast]
    let rationale: String

    init(
        id: UUID = UUID(),
        activity: ActivityType,
        score: Double,
        rank: Int,
        bestDays: [DailyForecast],
        rationale: String
    ) {
        self.id = id
        self.activity = activity
        self.score = score
        self.rank = rank
        self.bestDays = bestDays
        self.rationale = rationale
    }
}
