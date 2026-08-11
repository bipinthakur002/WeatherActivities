import SwiftUI

extension ActivityType {
    var cardGradient: LinearGradient {
        switch self {
        case .skiing:
            return LinearGradient(
                colors: [Color(red: 0.29, green: 0.56, blue: 0.89), Color(red: 0.13, green: 0.35, blue: 0.68)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .surfing:
            return LinearGradient(
                colors: [Color(red: 0.04, green: 0.69, blue: 0.72), Color(red: 0.02, green: 0.47, blue: 0.55)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .outdoorSightseeing:
            return LinearGradient(
                colors: [Color(red: 1.0, green: 0.65, blue: 0.0), Color(red: 0.88, green: 0.38, blue: 0.06)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        case .indoorSightseeing:
            return LinearGradient(
                colors: [Color(red: 0.55, green: 0.35, blue: 0.85), Color(red: 0.38, green: 0.20, blue: 0.70)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
        }
    }

    var accentColor: Color {
        switch self {
        case .skiing: return Color(red: 0.29, green: 0.56, blue: 0.89)
        case .surfing: return Color(red: 0.04, green: 0.69, blue: 0.72)
        case .outdoorSightseeing: return Color(red: 1.0, green: 0.65, blue: 0.0)
        case .indoorSightseeing: return Color(red: 0.55, green: 0.35, blue: 0.85)
        }
    }
}
