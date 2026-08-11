import SwiftUI

struct WeatherDayChip: View {
    let day: DailyForecast

    private var dayLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: day.date)
    }

    private var dateLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: day.date)
    }

    private var weatherIcon: String {
        switch day.weatherCode {
        case .clearSky, .mainlyClear: return "sun.max.fill"
        case .partlyCloudy: return "cloud.sun.fill"
        case .overcast: return "cloud.fill"
        case .fog, .depositionRimeFog: return "cloud.fog.fill"
        case .lightDrizzle, .moderateDrizzle, .denseDrizzle: return "cloud.drizzle.fill"
        case .lightRain, .moderateRain, .slightRainShowers, .moderateRainShowers: return "cloud.rain.fill"
        case .heavyRain, .violentRainShowers: return "cloud.heavyrain.fill"
        case .lightSnow, .moderateSnow, .snowGrains, .slightSnowShowers: return "cloud.snow.fill"
        case .heavySnow, .heavySnowShowers: return "snowflake"
        case .thunderstorm, .thunderstormWithHail, .thunderstormWithHeavyHail: return "cloud.bolt.fill"
        default: return "cloud.fill"
        }
    }

    private var iconColor: Color {
        switch day.weatherCode {
        case .clearSky, .mainlyClear: return Color(red: 1.0, green: 0.80, blue: 0.0)
        case .partlyCloudy: return Color(red: 1.0, green: 0.72, blue: 0.2)
        case .lightSnow, .moderateSnow, .heavySnow, .snowGrains,
             .slightSnowShowers, .heavySnowShowers: return Color(red: 0.55, green: 0.82, blue: 1.0)
        case .thunderstorm, .thunderstormWithHail, .thunderstormWithHeavyHail: return Color(red: 1.0, green: 0.85, blue: 0.2)
        default: return Color(red: 0.55, green: 0.75, blue: 1.0)
        }
    }

    var body: some View {
        VStack(spacing: 5) {
            Text(dayLabel.uppercased())
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(Color("SecondaryText"))

            Text(dateLabel)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color("SecondaryText"))

            Image(systemName: weatherIcon)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(iconColor)
                .symbolRenderingMode(.hierarchical)
                .frame(height: 24)

            Text("\(Int(day.maxTemperatureCelsius))°")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(Color("PrimaryText"))

            Text("\(Int(day.minTemperatureCelsius))°")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Color("SecondaryText"))
        }
        .padding(.vertical, 8)
        .frame(width: 56)
        .background(Color("CardBackground"))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color("SecondaryText").opacity(0.12), lineWidth: 1)
        )
    }
}
