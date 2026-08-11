# WeatherActivities

A native iOS application that lets users search for any city worldwide and receive a ranked list of activity recommendations — Skiing, Surfing, Outdoor Sightseeing, and Indoor Sightseeing — derived entirely from live 7-day weather forecast data.

---

## Project Overview

Two screens:

1. **Search** — type a city name (min 2 characters, debounced 350ms). Results come from the Open-Meteo Geocoding API with country flag and region shown per result.
2. **Activity Ranking** — all four activities ranked by suitability score, each with a score ring (0–100%), a data-driven rationale sentence, and the best forecast days shown as scrollable chips.

No backend, no API key, no paid services.

---

## Platform and Tooling

| Concern | Choice |
|---|---|
| Language | Swift 6 (strict concurrency enabled) |
| UI | SwiftUI (iOS 17+) |
| Async | async/await — no Combine, no callbacks |
| State | `@Observable` macro (not `ObservableObject`) |
| Testing | XCTest + PointFree swift-snapshot-testing |
| Minimum deployment | iOS 17.0 |

**async/await over Combine** — Combine is being de-emphasised by Apple. `async/await` with structured concurrency is more readable, easier to test, and `Task.cancel()` handles debounce transparently without a reactive framework.

**@Observable over ObservableObject** — eliminates `@Published` per-property and reduces unnecessary view re-renders by tracking only the properties each view body actually reads.

---

## Architecture and Technical Decisions

Clean Architecture with strict layer separation:

```
Sources/
├── Core/
│   ├── Domain/       # Zero UIKit/SwiftUI imports — entities, repository protocols, use cases
│   ├── Data/         # Network (DTOs, HTTPClient), repositories, UserDefaults cache
│   └── DI/           # AppDependencyContainer — single composition root
└── Features/
    ├── Search/
    ├── ActivityRanking/
    └── Common/Components/
```

- **Domain** defines protocols and pure Swift entities. No framework imports.
- **Data** implements those protocols. DTOs never cross the domain boundary — `.toDomain()` converts them at the boundary.
- **Features** depends on Domain protocols only. ViewModels receive use case protocols and have no knowledge of network or cache implementations.

State is modelled as typed enums with associated values (`idle / loading / loaded / error`) — no optional flags, no boolean soup. The UI switches exhaustively on these states.

`AppDependencyContainer` is the single composition root, owned by `WeatherActivitiesApp`. It creates concrete types and injects them as protocol types, making all ViewModels fully testable with mocks.

---

## How to Build and Run

**Prerequisites:** Xcode 16+

```bash
git clone <repo-url>
cd WeatherActivities
open WeatherActivities.xcodeproj
```

Select any iPhone simulator running iOS 17+ and press **⌘R**.

---

## How to Run Tests

Press **⌘U** in Xcode, or:

```bash
xcodebuild test \
  -project WeatherActivities.xcodeproj \
  -scheme WeatherActivities \
  -destination 'platform=iOS Simulator,OS=17.0,name=iPhone 16'
```

### Testing Strategy

| Layer | Test file(s) | What is verified |
|---|---|---|
| Domain — scoring | `RankActivitiesUseCaseTests`, `ScorerEdgeCaseTests` | Scoring direction, ranking order, best-day selection, hemisphere/season logic, edge cases |
| Domain — search | `SearchCitiesUseCaseTests` | Query validation, whitespace trimming, error propagation |
| Presentation | `ActivityRankingViewModelTests`, `SearchViewModelTests` | State transitions, debounce, duplicate load guard, error handling |
| Data — network | `NetworkServiceTests`, `GeocodingRepositoryTests`, `WeatherRepositoryTests` | HTTP error mapping, JSON decoding, cache hit/miss |
| Data — DTOs | `ForecastDTOTests`, `GeocodingDTOTests` | Field mapping, date parsing, unknown codes, mismatched array detection |
| Data — cache | `ForecastCacheTests` | Store/retrieve round-trip, TTL expiry, invalidation |
| Data — API | `APIEndpointTests` | URL construction, query encoding |
| UI — snapshot | `ActivityRankingCardSnapshotTests` | Visual regression for card variants (light/dark, top/low ranked) |

All test doubles are handwritten protocol mocks — no third-party mocking framework. Reference PNG images are committed alongside snapshot tests; `isRecording = false` so every run asserts.

---

## API Usage

Both APIs are free with no authentication required.

**Geocoding**
```
GET https://geocoding-api.open-meteo.com/v1/search
  ?name=<query>&count=10&language=en&format=json
```
Returns up to 10 city matches. `country` and `country_code` are optional — some territories omit them.

**Forecast**
```
GET https://api.open-meteo.com/v1/forecast
  ?latitude=<lat>&longitude=<lon>
  &daily=weathercode,temperature_2m_max,temperature_2m_min,
         precipitation_sum,snowfall_sum,windspeed_10m_max,
         windgusts_10m_max,uv_index_max,sunshine_duration
  &forecast_days=7&timezone=<city_timezone>&windspeed_unit=kmh
```
The city timezone from geocoding is passed so daily boundaries align with local midnight, not UTC.

---

## Activity Recommendation Logic

Each activity is scored per day (0.0–1.0) from API fields, then averaged across 7 days. Activities are ranked by descending score. Best days are selected by score then re-sorted chronologically.

**Skiing** — uses night (minimum) temperature as a mountain proxy since Open-Meteo returns town-level data and ski resorts sit ~5–13°C colder via atmospheric lapse rate. A 0.5× multiplier applies outside ski season (NH: Nov–Mar, SH: Jun–Sep).

| Signal | Weight |
|---|---|
| Snowfall (per 8cm) | up to 0.40 |
| Min temperature ≤0°C (linear decay to 10°C) | up to 0.35 |
| Clear sky + max temp ≤12°C | +0.12 |
| Snow weather code | +0.18 |
| Wind gusts >60 km/h | −0.15 |

**Surfing** — wind 15–35 km/h, temperature ≥16°C, low precipitation. Snowfall penalises score. Severe weather zeroes the day.

**Outdoor Sightseeing** — clear sky, temperature 18–24°C (linear taper beyond), low precipitation, sunshine duration.

**Indoor Sightseeing** — complementary to outdoor: `0.4 + (1 − outdoor_score) × 0.3`. Always viable; rises when outdoor conditions deteriorate.

The rationale sentence on each card is built from actual counted/averaged forecast values — no fixed string buckets.

---

## Assumptions

1. **Town-level data as mountain proxy** — Open-Meteo provides no altitude-adjusted forecasts. Night temperature and snowfall at town level are the only available cold/snow signals for ski scoring.
2. **Hemisphere-aware ski season** — Northern hemisphere: November–March. Southern hemisphere: June–September. Scores are halved outside these windows, not zeroed, because shoulder-season skiing exists.
3. **Surfing without coastal validation** — the API provides no geographic context beyond coordinates. An inland city will naturally score low on wind and temperature — no special-casing needed.
4. **WMO code subset** — the app maps the codes documented by Open-Meteo. Unknown codes fall back to `.unknown`, treated as overcast (not clear, not severe) — the most conservative default.
5. **1-hour cache TTL** — matches Open-Meteo's forecast update frequency.
6. **2-character minimum search** — single-character queries return hundreds of ambiguous results with no practical disambiguation value.

---

## Trade-offs and Omissions

| Item | Decision |
|---|---|
| No Combine | async/await with Task cancellation covers all async needs |
| UserDefaults cache | Appropriate for a ~2KB 7-day payload; Core Data would be over-engineered |
| No unit conversion (°F/mph) | Out of scope; a production app would detect locale and convert |
| No pagination on search | Open-Meteo caps results at 10 — sufficient for city disambiguation |
| No accessibility audit | VoiceOver and Dynamic Type are partially inherited from SwiftUI defaults but not formally verified |
| No analytics or crash reporting | Out of scope for this assignment |

---

## Production-Readiness Notes

- **SSL pinning** — `URLSession` uses default certificate validation. A production client would pin the Open-Meteo certificate.
- **Rate limiting** — no backoff beyond debouncing. Production should handle HTTP 429 with exponential backoff.
- **Accessibility** — formal VoiceOver audit, Dynamic Type at all size classes, contrast ratios verified with Accessibility Inspector.
- **Localisation** — UI strings are in `en.lproj/Localizable.strings`. Rationale sentences are English-only; production would use locale-aware format strings.
- **Error telemetry** — errors are surfaced to the user but not reported. Production would integrate a crash/error reporter.
- **iPad layout** — not tested; adaptive layout work would be required.

---

## Cross-Platform Delivery Notes

The Android equivalent would use Kotlin + Jetpack Compose, MVVM + Clean Architecture with the same layer boundaries, Kotlin Coroutines + Flow for async state, Retrofit for networking, Room or DataStore for caching, and Hilt for dependency injection.

The domain logic — scoring algorithms, API field selection, error taxonomy — is platform-agnostic and maps directly. The main delta is the async/state layer: `async/await + @Observable` on iOS maps to `StateFlow + ViewModel` on Android.
