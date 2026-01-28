import SwiftUI

// MARK: - Color Extensions

extension Color {
    static let appPrimary = Color("AccentColor")
    static let appBackground = Color(uiColor: .systemGroupedBackground)
    static let appSecondaryBackground = Color(uiColor: .secondarySystemGroupedBackground)
    static let appText = Color(uiColor: .label)
    static let appSecondaryText = Color(uiColor: .secondaryLabel)

    // カテゴリー別カラー
    static let slopeColor = Color.orange
    static let pitchColor = Color.blue
    static let materialColor = Color.green
    static let unitColor = Color.purple
}

// MARK: - View Extensions

extension View {
    /// 手袋対応の大きなタップエリア
    func largeTapArea() -> some View {
        self
            .frame(minWidth: 60, minHeight: 60)
            .contentShape(Rectangle())
    }

    /// 計算結果表示用のスタイル
    func resultStyle() -> some View {
        self
            .font(.system(size: 32, weight: .bold, design: .rounded))
            .foregroundColor(.appText)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }

    /// カード風の背景スタイル
    func cardStyle() -> some View {
        self
            .padding()
            .background(Color.appSecondaryBackground)
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }

    /// エラー表示用のスタイル
    func errorStyle() -> some View {
        self
            .font(.footnote)
            .foregroundColor(.red)
            .padding(.horizontal)
    }

    /// 入力フィールド用のスタイル
    func inputFieldStyle() -> some View {
        self
            .font(.system(size: 24, weight: .medium, design: .rounded))
            .keyboardType(.decimalPad)
            .padding()
            .background(Color.appSecondaryBackground)
            .cornerRadius(12)
    }

    /// Dynamic Type対応
    @ViewBuilder
    func dynamicTypeSize(minimum: DynamicTypeSize = .xSmall, maximum: DynamicTypeSize = .accessibility3) -> some View {
        self.dynamicTypeSize(minimum...maximum)
    }

    /// キーボードを閉じる
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

// MARK: - String Extensions

extension String {
    /// 数値としてパース可能か
    var isValidNumber: Bool {
        Double(self) != nil
    }

    /// Doubleに変換（失敗時はnil）
    var toDouble: Double? {
        Double(self.replacingOccurrences(of: ",", with: ""))
    }

    /// Intに変換（失敗時はnil）
    var toInt: Int? {
        Int(self.replacingOccurrences(of: ",", with: ""))
    }
}

// MARK: - Double Extensions

extension Double {
    /// 3桁区切りのフォーマット
    var formatted3Digits: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: self)) ?? String(self)
    }

    /// 小数点以下n桁でフォーマット
    func formatted(decimals: Int) -> String {
        String(format: "%.\(decimals)f", self)
    }
}

// MARK: - Date Extensions

extension Date {
    /// 日本語表記の日付フォーマット
    var japaneseFormatted: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "yyyy年M月d日 H:mm"
        return formatter.string(from: self)
    }

    /// 相対的な日時表示
    var relativeFormatted: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.unitsStyle = .short
        return formatter.localizedString(for: self, relativeTo: Date())
    }
}

// MARK: - Binding Extensions

extension Binding where Value == String {
    /// 数値のみを許可するBinding
    func numericOnly() -> Binding<String> {
        Binding<String>(
            get: { self.wrappedValue },
            set: { newValue in
                let filtered = newValue.filter { "0123456789.".contains($0) }
                // 小数点は1つだけ
                let dots = filtered.filter { $0 == "." }
                if dots.count <= 1 {
                    self.wrappedValue = filtered
                }
            }
        )
    }

    /// 整数のみを許可するBinding
    func integerOnly() -> Binding<String> {
        Binding<String>(
            get: { self.wrappedValue },
            set: { newValue in
                self.wrappedValue = newValue.filter { "0123456789".contains($0) }
            }
        )
    }
}

// MARK: - Environment Keys

struct HapticFeedbackKey: EnvironmentKey {
    static let defaultValue: Bool = true
}

extension EnvironmentValues {
    var hapticFeedbackEnabled: Bool {
        get { self[HapticFeedbackKey.self] }
        set { self[HapticFeedbackKey.self] = newValue }
    }
}

// MARK: - Haptic Feedback

struct HapticFeedback {
    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }

    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(type)
    }

    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }
}

// MARK: - Accessibility

extension View {
    func accessibilityCalculationResult(label: String, value: String) -> some View {
        self
            .accessibilityElement(children: .combine)
            .accessibilityLabel(label)
            .accessibilityValue(value)
    }
}
