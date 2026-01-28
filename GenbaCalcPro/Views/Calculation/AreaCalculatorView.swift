import SwiftUI

struct AreaCalculatorView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    @State private var selectedShape: AreaShapeType = .rectangle
    @State private var widthInput = ""
    @State private var heightInput = ""
    @State private var baseInput = ""
    @State private var radiusInput = ""
    @State private var topWidthInput = ""
    @State private var bottomWidthInput = ""
    @State private var selectedUnit = "m²"
    @State private var result: AreaResult?
    @State private var errorMessage: String?
    @State private var showingSaveAlert = false
    @State private var memoText = ""

    private let engine = CalculationEngine.shared
    private let units = ["m²", "cm²", "mm²"]

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 形状選択
                shapeSelector

                // 入力フィールド
                inputSection

                // 単位選択
                unitSelector

                // 計算ボタン
                LargeButton(title: "計算する", icon: "equal", color: .cyan) {
                    calculate()
                }

                // 結果表示
                if let result = result {
                    resultSection(result)
                }
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle("面積計算")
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

    // MARK: - Shape Selector

    private var shapeSelector: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("形状を選択")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(AreaShapeType.allCases) { shape in
                    ShapeButton(
                        title: shape.rawValue,
                        icon: shape.iconName,
                        isSelected: selectedShape == shape,
                        color: .cyan
                    ) {
                        HapticFeedback.selection()
                        withAnimation {
                            selectedShape = shape
                            clearInputs()
                        }
                    }
                }
            }
        }
    }

    // MARK: - Input Section

    @ViewBuilder
    private var inputSection: some View {
        VStack(spacing: 16) {
            switch selectedShape {
            case .rectangle:
                NumericInputField(
                    label: "幅",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $widthInput.numericOnly(),
                    errorMessage: nil
                )
                NumericInputField(
                    label: "高さ",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $heightInput.numericOnly(),
                    errorMessage: nil
                )

            case .triangle:
                NumericInputField(
                    label: "底辺",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $baseInput.numericOnly(),
                    errorMessage: nil
                )
                NumericInputField(
                    label: "高さ",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $heightInput.numericOnly(),
                    errorMessage: nil
                )

            case .circle:
                NumericInputField(
                    label: "半径",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $radiusInput.numericOnly(),
                    errorMessage: nil
                )

            case .trapezoid:
                NumericInputField(
                    label: "上辺",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $topWidthInput.numericOnly(),
                    errorMessage: nil
                )
                NumericInputField(
                    label: "下辺",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $bottomWidthInput.numericOnly(),
                    errorMessage: nil
                )
                NumericInputField(
                    label: "高さ",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $heightInput.numericOnly(),
                    errorMessage: nil
                )
            }

            if let error = errorMessage {
                Text(error)
                    .font(.system(size: 13))
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .cardStyle()
    }

    private var lengthUnit: String {
        switch selectedUnit {
        case "cm²": return "cm"
        case "mm²": return "mm"
        default: return "m"
        }
    }

    // MARK: - Unit Selector

    private var unitSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("単位")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            HStack(spacing: 8) {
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
                                    .fill(selectedUnit == unit ? Color.cyan : Color.appSecondaryBackground)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Result Section

    private func resultSection(_ result: AreaResult) -> some View {
        VStack(spacing: 16) {
            // 結果カード
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(result.shapeType)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.appSecondaryText)

                    Spacer()
                }

                ResultDisplayView(
                    title: "面積",
                    value: String(format: "%.4f", result.area),
                    unit: result.unit,
                    color: .cyan,
                    isLarge: true
                )

                Divider()

                // 入力値の表示
                ForEach(Array(result.dimensions.keys.sorted()), id: \.self) { key in
                    if let value = result.dimensions[key] {
                        HStack {
                            Text(key)
                                .font(.system(size: 14))
                                .foregroundColor(.appSecondaryText)
                            Spacer()
                            Text(String(format: "%.2f %@", value, lengthUnit))
                                .font(.system(size: 14, weight: .medium))
                        }
                    }
                }
            }
            .padding(20)
            .background(Color.appSecondaryBackground)
            .cornerRadius(16)

            // 履歴保存ボタン
            SecondaryButton(title: "履歴に保存", icon: "square.and.arrow.down") {
                showingSaveAlert = true
            }
        }
    }

    // MARK: - Calculation

    private func calculate() {
        hideKeyboard()
        errorMessage = nil

        switch selectedShape {
        case .rectangle:
            guard let width = widthInput.toDouble, let height = heightInput.toDouble else {
                errorMessage = "幅と高さを入力してください"
                return
            }
            result = engine.calculateRectangleArea(width: width, height: height, unit: selectedUnit)

        case .triangle:
            guard let base = baseInput.toDouble, let height = heightInput.toDouble else {
                errorMessage = "底辺と高さを入力してください"
                return
            }
            result = engine.calculateTriangleArea(base: base, height: height, unit: selectedUnit)

        case .circle:
            guard let radius = radiusInput.toDouble else {
                errorMessage = "半径を入力してください"
                return
            }
            result = engine.calculateCircleArea(radius: radius, unit: selectedUnit)

        case .trapezoid:
            guard let top = topWidthInput.toDouble,
                  let bottom = bottomWidthInput.toDouble,
                  let height = heightInput.toDouble else {
                errorMessage = "上辺、下辺、高さを入力してください"
                return
            }
            result = engine.calculateTrapezoidArea(topWidth: top, bottomWidth: bottom, height: height, unit: selectedUnit)
        }

        if result != nil {
            HapticFeedback.notification(.success)
        }
    }

    private func clearInputs() {
        widthInput = ""
        heightInput = ""
        baseInput = ""
        radiusInput = ""
        topWidthInput = ""
        bottomWidthInput = ""
        result = nil
        errorMessage = nil
    }

    private func saveToHistory() {
        guard let result = result else { return }

        let inputData = engine.encodeToJSON(result.dimensions)

        PersistenceController.shared.saveCalculation(
            type: .area,
            title: "\(result.shapeType)の面積 \(result.formattedArea)",
            inputData: inputData,
            resultData: engine.encodeToJSON(result),
            memo: memoText.isEmpty ? nil : memoText
        )

        memoText = ""
        HapticFeedback.notification(.success)
    }
}

// MARK: - Shape Button

struct ShapeButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 28))
                    .foregroundColor(isSelected ? .white : color)

                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(isSelected ? .white : .appText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? color : Color.appSecondaryBackground)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        AreaCalculatorView()
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
