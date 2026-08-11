import XCTest
import SnapshotTesting
import SwiftUI
@testable import WeatherActivities

@MainActor
final class ActivityRankingCardSnapshotTests: XCTestCase {

    private let isRecording = false

    func test_topRankedCard_lightMode() {
        let ranking = ActivityRankingFactory.make(
            activity: .outdoorSightseeing,
            score: 0.85,
            rank: 1
        )
        let view = ActivityRankingCardView(ranking: ranking, isTopRanked: true)
            .padding()
            .background(Color("PrimaryBackground"))
            .environment(\.colorScheme, .light)
            .frame(width: 390)

        assertSnapshot(
            of: UIHostingController(rootView: view),
            as: .image(on: .iPhone13Pro),
            record: isRecording
        )
    }

    func test_topRankedCard_darkMode() {
        let ranking = ActivityRankingFactory.make(
            activity: .skiing,
            score: 0.92,
            rank: 1
        )
        let view = ActivityRankingCardView(ranking: ranking, isTopRanked: true)
            .padding()
            .background(Color("PrimaryBackground"))
            .environment(\.colorScheme, .dark)
            .frame(width: 390)

        assertSnapshot(
            of: UIHostingController(rootView: view),
            as: .image(on: .iPhone13Pro),
            record: isRecording
        )
    }

    func test_lowRankedCard_lightMode() {
        let ranking = ActivityRankingFactory.make(
            activity: .skiing,
            score: 0.15,
            rank: 4
        )
        let view = ActivityRankingCardView(ranking: ranking, isTopRanked: false)
            .padding()
            .background(Color("PrimaryBackground"))
            .environment(\.colorScheme, .light)
            .frame(width: 390)

        assertSnapshot(
            of: UIHostingController(rootView: view),
            as: .image(on: .iPhone13Pro),
            record: isRecording
        )
    }

    func test_scoreRing_variousScores() {
        let view = HStack(spacing: 20) {
            ScoreRingView(score: 0.9, size: 60, lineWidth: 6)
            ScoreRingView(score: 0.5, size: 60, lineWidth: 6)
            ScoreRingView(score: 0.2, size: 60, lineWidth: 6)
        }
        .padding(24)
        .background(Color("CardBackground"))

        assertSnapshot(
            of: UIHostingController(rootView: view),
            as: .image(on: .iPhone13Pro),
            record: isRecording
        )
    }
}
