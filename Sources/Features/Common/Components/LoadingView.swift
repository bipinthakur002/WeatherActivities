import SwiftUI

struct LoadingView: View {
    let message: LocalizedStringKey
    @State private var phase = 0

    var body: some View {
        VStack(spacing: 32) {
            skeletonCards
            Text(message)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color("SecondaryText"))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 20)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                phase = 1
            }
        }
    }

    private var skeletonCards: some View {
        VStack(spacing: 14) {
            ForEach(0..<4, id: \.self) { index in
                SkeletonCard(phase: phase, delay: Double(index) * 0.15)
            }
        }
    }
}

private struct SkeletonCard: View {
    let phase: Int
    let delay: Double
    @State private var opacity: Double = 0.3

    var body: some View {
        HStack(spacing: 16) {
            Circle()
                .fill(Color("SecondaryBackground"))
                .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color("SecondaryBackground"))
                    .frame(height: 14)
                    .frame(maxWidth: .infinity)

                RoundedRectangle(cornerRadius: 6)
                    .fill(Color("SecondaryBackground"))
                    .frame(height: 10)
                    .frame(maxWidth: 160)
            }

            Spacer()

            Circle()
                .fill(Color("SecondaryBackground"))
                .frame(width: 52, height: 52)
        }
        .padding(20)
        .background(Color("CardBackground"))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .opacity(opacity)
        .onAppear {
            withAnimation(
                .easeInOut(duration: 1.1)
                .repeatForever(autoreverses: true)
                .delay(delay)
            ) {
                opacity = 1.0
            }
        }
    }
}
