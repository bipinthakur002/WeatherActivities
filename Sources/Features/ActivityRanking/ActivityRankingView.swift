import SwiftUI

struct ActivityRankingView: View {
    @State var viewModel: ActivityRankingViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color("PrimaryBackground")
                .ignoresSafeArea()

            switch viewModel.state {
            case .idle:
                Color.clear

            case .loading:
                VStack(spacing: 0) {
                    heroHeader(forecast: nil)
                    LoadingView(message: "loading_forecast")
                }

            case .loaded(let rankings):
                loadedView(rankings)

            case .error(let error):
                ErrorView(error: error) {
                    Task { await viewModel.refresh() }
                }
            }
        }
        .navigationBarHidden(true)
        .task { await viewModel.load() }
    }

    // MARK: - Loaded View

    private func loadedView(_ rankings: [ActivityRanking]) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                heroHeader(forecast: viewModel.forecast)
                    .padding(.bottom, 24)

                LazyVStack(spacing: 14) {
                    ForEach(rankings) { ranking in
                        ActivityRankingCardView(
                            ranking: ranking,
                            isTopRanked: ranking.rank == 1
                        )
                        .padding(.horizontal, 20)
                    }
                }
                .padding(.bottom, 32)
            }
        }
        .scrollIndicators(.hidden)
        .refreshable { await viewModel.refresh() }
    }

    // MARK: - Hero Header

    private func heroHeader(forecast: WeatherForecast?) -> some View {
        ZStack(alignment: .bottom) {
            heroGradient

            VStack(spacing: 0) {
                // Nav row
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(.ultraThinMaterial)
                                .frame(width: 40, height: 40)
                            Image(systemName: "chevron.left")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                    }

                    Spacer()

                    if let forecast, let first = forecast.daily.first, let last = forecast.daily.last {
                        Text(dateRangeLabel(from: first.date, to: last.date))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.75))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial.opacity(0.6))
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 60)

                Spacer()

                // City info
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: "mappin.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.7))
                        Text(viewModel.city.displayName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.7))
                    }

                    Text(viewModel.city.name)
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(.white)

                    if let forecast {
                        weatherSummaryPills(forecast: forecast)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
            }
        }
        .frame(height: 260)
    }

    private var heroGradient: some View {
        LinearGradient(
            colors: [
                Color(red: 0.10, green: 0.18, blue: 0.38),
                Color(red: 0.18, green: 0.30, blue: 0.55),
                Color(red: 0.25, green: 0.45, blue: 0.72)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.04))
                    .frame(width: 280, height: 280)
                    .offset(x: 100, y: -60)
                Circle()
                    .fill(Color.white.opacity(0.03))
                    .frame(width: 180, height: 180)
                    .offset(x: -80, y: 40)
            }
        )
        .ignoresSafeArea(edges: .top)
    }

    private func weatherSummaryPills(forecast: WeatherForecast) -> some View {
        let avgMax = forecast.daily.map(\.maxTemperatureCelsius).reduce(0, +) / Double(max(forecast.daily.count, 1))
        let totalRain = forecast.daily.map(\.precipitationSum).reduce(0, +)
        let clearDays = forecast.daily.filter { $0.weatherCode.isClear }.count

        return HStack(spacing: 8) {
            pillView(icon: "thermometer.medium", text: "\(Int(avgMax))° avg")
            pillView(icon: "drop.fill", text: String(format: "%.0fmm", totalRain))
            pillView(icon: "sun.max.fill", text: "\(clearDays) clear days")
        }
    }

    private func pillView(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
            Text(text)
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(.white.opacity(0.85))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.white.opacity(0.15))
        .clipShape(Capsule())
    }

    // MARK: - Helpers

    private func dateRangeLabel(from start: Date, to end: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return "\(f.string(from: start)) – \(f.string(from: end))"
    }
}
