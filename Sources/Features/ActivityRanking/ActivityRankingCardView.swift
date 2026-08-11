import SwiftUI

struct ActivityRankingCardView: View {
    let ranking: ActivityRanking
    let isTopRanked: Bool

    @State private var appeared = false
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            mainContent
            if !ranking.bestDays.isEmpty {
                bestDaysSection
            }
        }
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(cardBorder)
        .shadow(color: shadowColor, radius: isTopRanked ? 20 : 8, x: 0, y: isTopRanked ? 8 : 4)
        .scaleEffect(appeared ? 1.0 : 0.94)
        .opacity(appeared ? 1.0 : 0)
        .animation(.spring(response: 0.5, dampingFraction: 0.78).delay(Double(ranking.rank - 1) * 0.08), value: appeared)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: expanded)
        .onAppear { appeared = true }
    }

    // MARK: - Main Content

    private var mainContent: some View {
        HStack(alignment: .center, spacing: 16) {
            iconBadge
            textStack
            Spacer(minLength: 12)
            scoreSection
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
    }

    private var iconBadge: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(ranking.activity.cardGradient)
                .frame(width: 56, height: 56)
                .shadow(color: ranking.activity.accentColor.opacity(0.4), radius: 8, y: 4)

            VStack(spacing: 2) {
                Image(systemName: ranking.activity.systemIconName)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)

                rankLabel
            }
        }
    }

    private var rankLabel: some View {
        Group {
            if ranking.rank == 1 {
                Image(systemName: "crown.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color(red: 1.0, green: 0.85, blue: 0.2))
            } else {
                Text("#\(ranking.rank)")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
    }

    private var textStack: some View {
        VStack(alignment: .leading, spacing: 5) {
            // Activity name row — chevron sits inline here, always vertically centred
            HStack(alignment: .center, spacing: 6) {
                Text(String(localized: String.LocalizationValue(ranking.activity.localizedKey)))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color("PrimaryText"))

                Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color("SecondaryText").opacity(0.45))
            }

            Text(ranking.rationale)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color("SecondaryText"))
                .lineLimit(expanded ? nil : 1)
                .fixedSize(horizontal: false, vertical: true)
        }
        .contentShape(Rectangle())
        .onTapGesture { expanded.toggle() }
    }

    private var scoreSection: some View {
        ScoreRingView(score: ranking.score, size: 58, lineWidth: 5)
    }

    // MARK: - Best Days

    private var bestDaysSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Divider()
                .overlay(Color("SecondaryText").opacity(0.1))
                .padding(.horizontal, 20)

            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "label_best_days"))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color("SecondaryText"))
                    .textCase(.uppercase)
                    .tracking(0.8)
                    .padding(.horizontal, 20)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(ranking.bestDays, id: \.date) { day in
                            WeatherDayChip(day: day)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 18)
                }
            }
        }
    }

    // MARK: - Styling

    @ViewBuilder
    private var cardBackground: some View {
        if isTopRanked {
            ZStack {
                Color("CardBackground")
                LinearGradient(
                    colors: [ranking.activity.accentColor.opacity(0.08), Color.clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        } else {
            Color("CardBackground")
        }
    }

    private var cardBorder: some View {
        RoundedRectangle(cornerRadius: 24)
            .stroke(
                isTopRanked
                    ? ranking.activity.accentColor.opacity(0.35)
                    : Color("SecondaryText").opacity(0.08),
                lineWidth: isTopRanked ? 1.5 : 1
            )
    }

    private var shadowColor: Color {
        isTopRanked ? ranking.activity.accentColor.opacity(0.25) : Color.black.opacity(0.06)
    }
}
