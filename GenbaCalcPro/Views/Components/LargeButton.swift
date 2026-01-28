import SwiftUI

struct LargeButton: View {
    let title: String
    let icon: String?
    let color: Color
    let action: () -> Void

    @Environment(\.hapticFeedbackEnabled) private var hapticEnabled

    init(
        title: String,
        icon: String? = nil,
        color: Color = .appPrimary,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.color = color
        self.action = action
    }

    var body: some View {
        Button(action: {
            if hapticEnabled {
                HapticFeedback.impact(.medium)
            }
            action()
        }) {
            HStack(spacing: 12) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .background(color)
            .cornerRadius(16)
        }
        .buttonStyle(LargeButtonStyle())
        .accessibilityLabel(title)
        .accessibilityHint("ボタンをタップして\(title)を実行")
    }
}

struct LargeButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct SecondaryButton: View {
    let title: String
    let icon: String?
    let action: () -> Void

    @Environment(\.hapticFeedbackEnabled) private var hapticEnabled

    init(
        title: String,
        icon: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: {
            if hapticEnabled {
                HapticFeedback.selection()
            }
            action()
        }) {
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .medium))
                }
                Text(title)
                    .font(.system(size: 16, weight: .medium))
            }
            .foregroundColor(.appPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(Color.appPrimary.opacity(0.1))
            .cornerRadius(12)
        }
        .buttonStyle(LargeButtonStyle())
    }
}

struct CalculationTypeButton: View {
    let type: CalculationType
    let action: () -> Void

    @Environment(\.hapticFeedbackEnabled) private var hapticEnabled

    var body: some View {
        Button(action: {
            if hapticEnabled {
                HapticFeedback.impact(.light)
            }
            action()
        }) {
            VStack(spacing: 12) {
                Image(systemName: type.iconName)
                    .font(.system(size: 28, weight: .medium))
                    .foregroundColor(categoryColor)

                Text(type.displayName)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.appText)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 100)
            .background(categoryColor.opacity(0.1))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(categoryColor.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(LargeButtonStyle())
        .accessibilityLabel(type.displayName)
        .accessibilityHint("\(type.displayName)計算を開始")
    }

    private var categoryColor: Color {
        switch type.category {
        case .slope: return .slopeColor
        case .pitch: return .pitchColor
        case .material: return .materialColor
        case .unit: return .unitColor
        case .measurement: return .cyan
        }
    }
}

#Preview("Large Button") {
    VStack(spacing: 20) {
        LargeButton(title: "計算する", icon: "equal", color: .blue) {}
        SecondaryButton(title: "クリア", icon: "xmark.circle") {}
        LargeButton(title: "履歴に保存", icon: "square.and.arrow.down", color: .green) {}
    }
    .padding()
}

#Preview("Calculation Type Button") {
    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
        ForEach(CalculationType.allCases) { type in
            CalculationTypeButton(type: type) {}
        }
    }
    .padding()
}
