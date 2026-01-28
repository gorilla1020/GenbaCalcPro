import SwiftUI

enum UnitConversionType {
    case shakuCm
    case tsuboSqm
    case sunMm

    var title: String {
        switch self {
        case .shakuCm: return "尺 ⇔ cm 変換"
        case .tsuboSqm: return "坪 ⇔ m² 変換"
        case .sunMm: return "寸 ⇔ mm 変換"
        }
    }

    var calculationType: CalculationType {
        switch self {
        case .shakuCm: return .unitShakuToMetric
        case .tsuboSqm: return .unitTsuboToSqm
        case .sunMm: return .unitSunToMm
        }
    }

    var shakkanUnit: String {
        switch self {
        case .shakuCm: return "尺"
        case .tsuboSqm: return "坪"
        case .sunMm: return "寸"
        }
    }

    var metricUnit: String {
        switch self {
        case .shakuCm: return "cm"
        case .tsuboSqm: return "m²"
        case .sunMm: return "mm"
        }
    }

    var conversionFactor: Double {
        switch self {
        case .shakuCm: return 30.303  // 1尺 = 30.303cm
        case .tsuboSqm: return 3.30579 // 1坪 = 3.30579m²
        case .sunMm: return 30.303    // 1寸 = 30.303mm
        }
    }

    var color: Color { .unitColor }
}

struct UnitConverterView: View {
    let conversionType: UnitConversionType

    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    @State private var shakkanInput = ""
    @State private var metricInput = ""
    @State private var lastEditedField: EditedField = .none
    @State private var result: UnitConversionResult?
    @State private var showingSaveAlert = false
    @State private var memoText = ""

    private let engine = CalculationEngine.shared

    enum EditedField {
        case none
        case shakkan
        case metric
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // メイン変換カード
                conversionCard

                // クイック変換
                quickConversionSection

                // 履歴保存ボタン（結果がある場合のみ）
                if result != nil {
                    SecondaryButton(title: "履歴に保存", icon: "square.and.arrow.down") {
                        showingSaveAlert = true
                    }
                }

                // 参考情報
                referenceSection
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle(conversionType.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完了") {
                    hideKeyboard()
                }
            }
        }
        .alert("履歴に保存", isPresented: $showingSaveAlert) {
            TextField("メモ（任意）", text: $memoText)
            Button("保存") {
                saveToHistory()
            }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("この計算結果を履歴に保存しますか？")
        }
    }

    // MARK: - Conversion Card

    private var conversionCard: some View {
        VStack(spacing: 20) {
            // 尺貫法入力
            UnitInputField(
                label: conversionType.shakkanUnit,
                placeholder: "0",
                value: $shakkanInput,
                color: conversionType.color
            )
            .onChange(of: shakkanInput) { _, newValue in
                if lastEditedField == .shakkan || lastEditedField == .none {
                    lastEditedField = .shakkan
                    convertFromShakkan(newValue)
                }
            }

            // 変換矢印
            HStack {
                Spacer()

                Button(action: swapValues) {
                    Image(systemName: "arrow.up.arrow.down.circle.fill")
                        .font(.system(size: 36))
                        .foregroundColor(conversionType.color)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("値を入れ替える")

                Spacer()
            }

            // メートル法入力
            UnitInputField(
                label: conversionType.metricUnit,
                placeholder: "0",
                value: $metricInput,
                color: conversionType.color
            )
            .onChange(of: metricInput) { _, newValue in
                if lastEditedField == .metric {
                    convertFromMetric(newValue)
                }
            }
        }
        .padding(20)
        .background(Color.appSecondaryBackground)
        .cornerRadius(16)
    }

    // MARK: - Quick Conversion Section

    private var quickConversionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("よく使う値")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appSecondaryText)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(quickValues, id: \.shakkan) { value in
                    QuickValueButton(
                        shakkanValue: value.shakkan,
                        shakkanUnit: conversionType.shakkanUnit,
                        metricValue: value.metric,
                        metricUnit: conversionType.metricUnit,
                        color: conversionType.color
                    ) {
                        shakkanInput = String(format: "%.2f", value.shakkan)
                        lastEditedField = .shakkan
                        convertFromShakkan(shakkanInput)
                    }
                }
            }
        }
    }

    private var quickValues: [(shakkan: Double, metric: Double)] {
        let factor = conversionType.conversionFactor
        switch conversionType {
        case .shakuCm:
            return [
                (1, factor),
                (3, factor * 3),
                (6, factor * 6),
                (10, factor * 10)
            ]
        case .tsuboSqm:
            return [
                (1, factor),
                (10, factor * 10),
                (20, factor * 20),
                (30, factor * 30)
            ]
        case .sunMm:
            return [
                (1, factor),
                (3, factor * 3),
                (5, factor * 5),
                (10, factor * 10)
            ]
        }
    }

    // MARK: - Reference Section

    private var referenceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("尺貫法の基準")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appSecondaryText)

            VStack(alignment: .leading, spacing: 8) {
                switch conversionType {
                case .shakuCm:
                    ReferenceInfoRow(title: "1尺", value: "= 30.303 cm")
                    ReferenceInfoRow(title: "1間 (6尺)", value: "= 181.818 cm")
                    ReferenceInfoRow(title: "1丈 (10尺)", value: "= 303.03 cm")
                    ReferenceInfoRow(title: "1寸 (1/10尺)", value: "= 3.0303 cm")

                case .tsuboSqm:
                    ReferenceInfoRow(title: "1坪", value: "= 3.30579 m²")
                    ReferenceInfoRow(title: "1坪", value: "= 約2畳")
                    ReferenceInfoRow(title: "10坪", value: "= 約33 m²")
                    ReferenceInfoRow(title: "30坪", value: "= 約99 m² (一般住宅)")

                case .sunMm:
                    ReferenceInfoRow(title: "1寸", value: "= 30.303 mm")
                    ReferenceInfoRow(title: "1尺 (10寸)", value: "= 303.03 mm")
                    ReferenceInfoRow(title: "1分 (1/10寸)", value: "= 3.0303 mm")
                    ReferenceInfoRow(title: "3寸", value: "= 約91 mm (釘など)")
                }
            }
        }
        .padding()
        .background(Color.appSecondaryBackground)
        .cornerRadius(12)
    }

    // MARK: - Conversion Logic

    private func convertFromShakkan(_ value: String) {
        guard let shakkan = value.toDouble, shakkan >= 0 else {
            metricInput = ""
            result = nil
            return
        }

        let metric = shakkan * conversionType.conversionFactor
        metricInput = formatValue(metric)

        result = UnitConversionResult(
            fromValue: shakkan,
            fromUnit: conversionType.shakkanUnit,
            toValue: metric,
            toUnit: conversionType.metricUnit
        )
    }

    private func convertFromMetric(_ value: String) {
        guard let metric = value.toDouble, metric >= 0 else {
            shakkanInput = ""
            result = nil
            return
        }

        let shakkan = metric / conversionType.conversionFactor
        shakkanInput = formatValue(shakkan)

        result = UnitConversionResult(
            fromValue: metric,
            fromUnit: conversionType.metricUnit,
            toValue: shakkan,
            toUnit: conversionType.shakkanUnit
        )
    }

    private func formatValue(_ value: Double) -> String {
        if value == 0 { return "0" }
        if value >= 1000 {
            return String(format: "%.1f", value)
        } else if value >= 1 {
            return String(format: "%.4f", value)
        } else {
            return String(format: "%.6f", value)
        }
    }

    private func swapValues() {
        HapticFeedback.impact(.light)

        let temp = shakkanInput
        shakkanInput = metricInput
        metricInput = temp

        if lastEditedField == .shakkan {
            lastEditedField = .metric
        } else {
            lastEditedField = .shakkan
        }

        // 再計算
        if lastEditedField == .shakkan {
            convertFromShakkan(shakkanInput)
        } else {
            convertFromMetric(metricInput)
        }
    }

    private func saveToHistory() {
        guard let result = result else { return }

        let inputData = "{\"shakkan\": \"\(shakkanInput)\", \"metric\": \"\(metricInput)\"}"

        PersistenceController.shared.saveCalculation(
            type: conversionType.calculationType,
            title: "\(result.fromValue.formatted(decimals: 2))\(result.fromUnit) → \(result.toValue.formatted(decimals: 2))\(result.toUnit)",
            inputData: inputData,
            resultData: engine.encodeToJSON(result),
            memo: memoText.isEmpty ? nil : memoText
        )

        memoText = ""
        HapticFeedback.notification(.success)
    }
}

// MARK: - Supporting Views

struct UnitInputField: View {
    let label: String
    let placeholder: String
    @Binding var value: String
    let color: Color

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(color)

            HStack {
                TextField(placeholder, text: $value)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .keyboardType(.decimalPad)
                    .focused($isFocused)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.appText)

                Text(label)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.appSecondaryText)
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.appBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isFocused ? color : Color.clear, lineWidth: 2)
                    )
            )
        }
    }
}

struct QuickValueButton: View {
    let shakkanValue: Double
    let shakkanUnit: String
    let metricValue: Double
    let metricUnit: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text("\(shakkanValue.formatted(decimals: 0))\(shakkanUnit)")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.appText)

                Text("= \(metricValue.formatted(decimals: 2))\(metricUnit)")
                    .font(.system(size: 12))
                    .foregroundColor(.appSecondaryText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(color.opacity(0.1))
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview("Shaku to cm") {
    NavigationStack {
        UnitConverterView(conversionType: .shakuCm)
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}

#Preview("Tsubo to sqm") {
    NavigationStack {
        UnitConverterView(conversionType: .tsuboSqm)
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
