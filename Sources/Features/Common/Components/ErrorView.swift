import SwiftUI

struct ErrorView: View {
    let error: AppError
    let retryAction: (() -> Void)?

    var body: some View {
        VStack(spacing: 28) {
            ZStack {
                Circle()
                    .fill(Color(red: 1.0, green: 0.35, blue: 0.35).opacity(0.12))
                    .frame(width: 88, height: 88)

                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(Color(red: 1.0, green: 0.35, blue: 0.35))
                    .symbolEffect(.pulse)
            }

            VStack(spacing: 10) {
                Text(error.errorDescription ?? String(localized: "error_generic_title"))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color("PrimaryText"))
                    .multilineTextAlignment(.center)

                if let suggestion = error.recoverySuggestion {
                    Text(suggestion)
                        .font(.subheadline)
                        .foregroundStyle(Color("SecondaryText"))
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
            }

            if let retry = retryAction {
                Button(action: retry) {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.clockwise")
                            .font(.subheadline.weight(.semibold))
                        Text(String(localized: "action_retry"))
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                    .shadow(color: Color.accentColor.opacity(0.4), radius: 12, y: 4)
                }
            }
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
