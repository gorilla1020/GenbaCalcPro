import SwiftUI

enum MaterialMixType {
    case paint
    case concrete
    case mortar

    var title: String {
        switch self {
        case .paint: return "塗料配合計算"
        case .concrete: return "コンクリート配合計算"
        case .mortar: return "モルタル配合計算"
        }
    }

    var calculationType: CalculationType {
        switch self {
        case .paint: return .paintMix
        case .concrete: return .concreteMix
        case .mortar: return .mortarMix
        }
    }

    var color: Color { .materialColor }

    var defaultUnit: String {
        switch self {
        case .paint: return "kg"
        case .concrete, .mortar: return "L"
        }
    }
}

struct MaterialMixView: View {
    let mixType: MaterialMixType

    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    @State private var amountInput = ""
    @State private var selectedUnit: String
    @State private var selectedPaintRatio: PaintMixRatio = .ratio_2_1
    @State private var selectedConcreteRatio: ConcreteMixRatio = .standard
    @State private var selectedMortarRatio: MortarMixRatio = .standard
    @State private var result: MaterialMixResult?
    @State private var errorMessage: String?
    @State private var showingSaveAlert = false
    @State private var memoText = ""

    private let engine = CalculationEngine.shared

    init(mixType: MaterialMixType) {
        self.mixType = mixType
        _selectedUnit = State(initialValue: mixType.defaultUnit)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 配合比選択
                ratioSelector

                // 入力フィールド
                inputSection

                // 計算ボタン
                LargeButton(title: "計算する", icon: "equal", color: mixType.color) {
                    calculate()
                }

                // 結果表示
                if let result = result {
                    resultSection(result)
                }

                // 参考情報
                referenceSection
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle(mixType.title)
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

    // MARK: - Ratio Selector

    @ViewBuilder
    private var ratioSelector: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("配合比")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            switch mixType {
            case .paint:
                paintRatioSelector

            case .concrete:
                concreteRatioSelector

            case .mortar:
                mortarRatioSelector
            }
        }
    }

    private var paintRatioSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(PaintMixRatio.allCases) { ratio in
                    RatioButton(
                        title: ratio.rawValue,
                        subtitle: ratio.displayName,
                        isSelected: selectedPaintRatio == ratio,
                        color: mixType.color
                    ) {
                        HapticFeedback.selection()
                        selectedPaintRatio = ratio
                        result = nil
                    }
                }
            }
            .padding(.horizontal, 4)
        }
    }

    private var concreteRatioSelector: some View {
        VStack(spacing: 8) {
            ForEach(ConcreteMixRatio.allCases) { ratio in
                RatioButton(
                    title: ratio.displayName,
                    subtitle: "セメント:\(Int(ratio.cement)) / 砂:\(ratio.sand.formatted(decimals: 1)) / 砂利:\(Int(ratio.gravel))",
                    isSelected: selectedConcreteRatio == ratio,
                    color: mixType.color,
                    isFullWidth: true
                ) {
                    HapticFeedback.selection()
                    selectedConcreteRatio = ratio
                    result = nil
                }
            }
        }
    }

    private var mortarRatioSelector: some View {
        VStack(spacing: 8) {
            ForEach(MortarMixRatio.allCases) { ratio in
                RatioButton(
                    title: ratio.displayName,
                    subtitle: "セメント:\(Int(ratio.cement)) / 砂:\(Int(ratio.sand))",
                    isSelected: selectedMortarRatio == ratio,
                    color: mixType.color,
                    isFullWidth: true
                ) {
                    HapticFeedback.selection()
                    selectedMortarRatio = ratio
                    result = nil
                }
            }
        }
    }

    // MARK: - Input Section

    private var inputSection: some View {
        VStack(spacing: 16) {
            NumericInputField(
                label: "必要量（合計）",
                placeholder: "例: 10",
                unit: selectedUnit,
                value: $amountInput.numericOnly(),
                errorMessage: errorMessage
            )

            // 単位選択
            unitSelector
        }
        .cardStyle()
    }

    private var unitSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("単位")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            HStack(spacing: 8) {
                let units = mixType == .paint ? ["kg", "L", "g"] : ["L", "m³", "kg"]
                ForEach(units, id: \.self) { unit in
                    Button(action: {
                        HapticFeedback.selection()
                        selectedUnit = unit
                    }) {
                        Text(unit)
                            .font(.system(size: 14, weight: selectedUnit == unit ? .semibold : .regular))
                            .foregroundColor(selectedUnit == unit ? .white : .appText)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(selectedUnit == unit ? mixType.color : Color.appSecondaryBackground)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Result Section

    private func resultSection(_ result: MaterialMixResult) -> some View {
        VStack(spacing: 16) {
            MaterialResultCard(result: result, color: mixType.color)

            // 履歴保存ボタン
            SecondaryButton(title: "履歴に保存", icon: "square.and.arrow.down") {
                showingSaveAlert = true
            }
        }
    }

    // MARK: - Reference Section

    @ViewBuilder
    private var referenceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("参考情報")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appSecondaryText)

            switch mixType {
            case .paint:
                paintReference

            case .concrete:
                concreteReference

            case .mortar:
                mortarReference
            }
        }
        .padding()
        .background(Color.appSecondaryBackground)
        .cornerRadius(12)
    }

    private var paintReference: some View {
        VStack(alignment: .leading, spacing: 8) {
            ReferenceInfoRow(title: "一般的な比率", value: "主剤:硬化剤 = 2:1 〜 4:1")
            ReferenceInfoRow(title: "エポキシ塗料", value: "2:1 が多い")
            ReferenceInfoRow(title: "ウレタン塗料", value: "4:1 〜 10:1")
            ReferenceInfoRow(title: "注意", value: "製品の仕様書を必ず確認")
        }
    }

    private var concreteReference: some View {
        VStack(alignment: .leading, spacing: 8) {
            ReferenceInfoRow(title: "標準配合(1:2:4)", value: "一般的な用途")
            ReferenceInfoRow(title: "富配合(1:1.5:3)", value: "高強度が必要な場合")
            ReferenceInfoRow(title: "貧配合(1:3:6)", value: "基礎など大量に必要な場合")
            ReferenceInfoRow(title: "水の目安", value: "セメント重量の約50-60%")
        }
    }

    private var mortarReference: some View {
        VStack(alignment: .leading, spacing: 8) {
            ReferenceInfoRow(title: "標準配合(1:3)", value: "一般的な左官作業")
            ReferenceInfoRow(title: "富配合(1:2)", value: "高強度・防水性が必要")
            ReferenceInfoRow(title: "貧配合(1:4)", value: "下地塗り、大量使用時")
            ReferenceInfoRow(title: "水の目安", value: "混合物の約15-20%")
        }
    }

    // MARK: - Calculation

    private func calculate() {
        hideKeyboard()
        errorMessage = nil

        guard let amount = amountInput.toDouble else {
            errorMessage = "必要量を入力してください"
            return
        }

        let validation = engine.validatePositiveNumber(amount, fieldName: "必要量")
        guard validation.isValid else {
            errorMessage = validation.errorMessage
            return
        }

        switch mixType {
        case .paint:
            result = engine.calculatePaintMix(totalAmount: amount, ratio: selectedPaintRatio, unit: selectedUnit)

        case .concrete:
            result = engine.calculateConcreteMix(totalVolume: amount, ratio: selectedConcreteRatio, unit: selectedUnit)

        case .mortar:
            result = engine.calculateMortarMix(totalVolume: amount, ratio: selectedMortarRatio, unit: selectedUnit)
        }

        if result != nil {
            HapticFeedback.notification(.success)
        }
    }

    private func saveToHistory() {
        guard let result = result else { return }

        var ratioString: String
        switch mixType {
        case .paint:
            ratioString = selectedPaintRatio.rawValue
        case .concrete:
            ratioString = selectedConcreteRatio.rawValue
        case .mortar:
            ratioString = selectedMortarRatio.rawValue
        }

        let inputData = "{\"amount\": \(amountInput), \"unit\": \"\(selectedUnit)\", \"ratio\": \"\(ratioString)\"}"

        PersistenceController.shared.saveCalculation(
            type: mixType.calculationType,
            title: "\(mixType.title) \(amountInput)\(selectedUnit)",
            inputData: inputData,
            resultData: engine.encodeToJSON(result),
            memo: memoText.isEmpty ? nil : memoText
        )

        memoText = ""
        HapticFeedback.notification(.success)
    }
}

// MARK: - Supporting Views

struct RatioButton: View {
    let title: String
    let subtitle: String
    let isSelected: Bool
    let color: Color
    var isFullWidth: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: isFullWidth ? .leading : .center, spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .white : .appText)

                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(isSelected ? .white.opacity(0.8) : .appSecondaryText)
                    .lineLimit(1)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: isFullWidth ? .infinity : nil, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? color : Color.appSecondaryBackground)
            )
        }
        .buttonStyle(.plain)
    }
}

struct ReferenceInfoRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 13))
                .foregroundColor(.appSecondaryText)
                .frame(width: 120, alignment: .leading)

            Text(value)
                .font(.system(size: 13))
                .foregroundColor(.appText)

            Spacer()
        }
    }
}

#Preview("Paint Mix") {
    NavigationStack {
        MaterialMixView(mixType: .paint)
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}

#Preview("Concrete Mix") {
    NavigationStack {
        MaterialMixView(mixType: .concrete)
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
