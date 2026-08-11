import SwiftUI

struct ScoreRingView: View {
    let score: Double
    let size: CGFloat
    let lineWidth: CGFloat

    private var color: Color {
        if score >= 0.7 { return Color(red: 0.18, green: 0.80, blue: 0.44) }
        if score >= 0.45 { return Color(red: 1.0, green: 0.62, blue: 0.04) }
        return Color(red: 0.95, green: 0.33, blue: 0.33)
    }

    private var trackColor: Color { color.opacity(0.15) }

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: score)
                .stroke(
                    color,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 1.0, dampingFraction: 0.7), value: score)

            VStack(spacing: 0) {
                Text("\(Int(score * 100))")
                    .font(.system(size: size * 0.30, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
                Text("%")
                    .font(.system(size: size * 0.16, weight: .semibold, design: .rounded))
                    .foregroundStyle(color.opacity(0.7))
            }
        }
        .frame(width: size, height: size)
    }
}
