import SwiftUI

struct SearchView: View {
    @State private var viewModel: SearchViewModel
    private let container: AppDependencyContainer

    init(container: AppDependencyContainer) {
        self.container = container
        self._viewModel = State(wrappedValue: container.makeSearchViewModel())
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color("PrimaryBackground")
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    searchHeader
                    contentArea
                }
            }
            .navigationBarHidden(true)
        }
    }

    // MARK: - Header

    private var searchHeader: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [
                    Color(red: 0.10, green: 0.18, blue: 0.38),
                    Color(red: 0.18, green: 0.30, blue: 0.55)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay(
                Circle()
                    .fill(Color.white.opacity(0.04))
                    .frame(width: 220, height: 220)
                    .offset(x: 120, y: -30)
            )
            .ignoresSafeArea(edges: .top)

            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "nav_title_search"))
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(.white)

                    Text(String(localized: "search_idle_subtitle"))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.65))
                }

                searchBar
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 36)
            .padding(.top, 60)
        }
        .clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius: 0, bottomLeadingRadius: 28,
                bottomTrailingRadius: 28, topTrailingRadius: 0,
                style: .continuous
            )
        )
        .shadow(color: .black.opacity(0.15), radius: 12, x: 0, y: 6)
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))

            TextField(String(localized: "search_placeholder"), text: $viewModel.query)
                .textFieldStyle(.plain)
                .font(.body)
                .foregroundStyle(.white)
                .tint(.white)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .accessibilityIdentifier("citySearchField")

            if !viewModel.query.isEmpty {
                Button(action: viewModel.clearSearch) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .accessibilityLabel(String(localized: "action_clear_search"))
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.25), value: viewModel.query.isEmpty)
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(.white.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(.white.opacity(0.2), lineWidth: 1)
        )
    }

    // MARK: - Content Area

    @ViewBuilder
    private var contentArea: some View {
        ZStack {
            Color("PrimaryBackground")
            switch viewModel.state {
            case .idle:
                idlePlaceholder
            case .searching:
                searchingIndicator
            case .results(let cities):
                cityList(cities)
            case .empty:
                emptyState
            case .error(let error):
                ErrorView(error: error, retryAction: nil)
            }
        }
    }

    private var idlePlaceholder: some View {
        VStack(spacing: 20) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.08))
                    .frame(width: 110, height: 110)
                Circle()
                    .fill(Color.accentColor.opacity(0.05))
                    .frame(width: 150, height: 150)
                Image(systemName: "globe.europe.africa.fill")
                    .font(.system(size: 52))
                    .foregroundStyle(Color.accentColor.opacity(0.5))
            }

            VStack(spacing: 8) {
                Text(String(localized: "search_idle_title"))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color("PrimaryText"))

                Text("Type at least 2 characters to search")
                    .font(.subheadline)
                    .foregroundStyle(Color("SecondaryText"))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }

            Spacer()
        }
    }

    private var searchingIndicator: some View {
        VStack(spacing: 16) {
            Spacer()
            ProgressView()
                .tint(Color.accentColor)
                .scaleEffect(1.2)
            Text(String(localized: "search_searching"))
                .font(.subheadline)
                .foregroundStyle(Color("SecondaryText"))
            Spacer()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color("SecondaryBackground"))
                    .frame(width: 100, height: 100)
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 36, weight: .light))
                    .foregroundStyle(Color("SecondaryText").opacity(0.5))
            }

            VStack(spacing: 8) {
                Text(String(localized: "search_no_results"))
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Color("PrimaryText"))

                Text(String(localized: "search_no_results_subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(Color("SecondaryText"))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            Spacer()
        }
    }

    private func cityList(_ cities: [City]) -> some View {
        List(cities) { city in
            NavigationLink {
                ActivityRankingView(
                    viewModel: container.makeActivityRankingViewModel(for: city)
                )
            } label: {
                CityRowView(city: city)
            }
            .listRowBackground(Color("CardBackground"))
            .listRowSeparatorTint(Color("SecondaryText").opacity(0.12))
            .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color("PrimaryBackground"))
        .scrollDismissesKeyboard(.immediately)
        .padding(.top, 8)
        .accessibilityIdentifier("citySearchResults")
    }
}

// MARK: - City Row

struct CityRowView: View {
    let city: City

    private var flagEmoji: String {
        guard city.countryCode.count == 2 else { return "🌍" }
        let base: UInt32 = 127397
        return city.countryCode.uppercased().unicodeScalars.compactMap {
            Unicode.Scalar(base + $0.value).map(String.init)
        }.joined()
    }

    var body: some View {
        HStack(spacing: 14) {
            Text(flagEmoji)
                .font(.system(size: 32))
                .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 3) {
                Text(city.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color("PrimaryText"))

                HStack(spacing: 4) {
                    if let region = city.adminRegion, !region.isEmpty {
                        Text(region)
                            .font(.caption)
                            .foregroundStyle(Color("SecondaryText"))
                        Text("·")
                            .foregroundStyle(Color("SecondaryText").opacity(0.4))
                    }
                    Text(city.country)
                        .font(.caption)
                        .foregroundStyle(Color("SecondaryText"))
                }
            }

            Spacer()
        }
        .padding(.vertical, 10)
    }
}
