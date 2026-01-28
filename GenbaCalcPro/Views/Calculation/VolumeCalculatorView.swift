import SwiftUI

struct VolumeCalculatorView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    @State private var selectedShape: VolumeShapeType = .rectangular
    @State private var widthInput = ""
    @State private var heightInput = ""
    @State private var depthInput = ""
    @State private var radiusInput = ""
    @State private var selectedUnit = "m³"
    @State private var result: VolumeResult?
    @State private var errorMessage: String?
    @State private var showingSaveAlert = false
    @State private var memoText = ""

    private let engine = CalculationEngine.shared
    private let units = ["m³", "cm³", "L", "mm³"]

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
                LargeButton(title: "計算する", icon: "equal", color: .indigo) {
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
        .navigationTitle("体積計算")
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
                ForEach(VolumeShapeType.allCases) { shape in
                    ShapeButton(
                        title: shape.rawValue,
                        icon: shape.iconName,
                        isSelected: selectedShape == shape,
                        color: .indigo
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
            case .rectangular:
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
                NumericInputField(
                    label: "奥行き",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $depthInput.numericOnly(),
                    errorMessage: nil
                )

            case .cylinder:
                NumericInputField(
                    label: "半径",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $radiusInput.numericOnly(),
                    errorMessage: nil
                )
                NumericInputField(
                    label: "高さ",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $heightInput.numericOnly(),
                    errorMessage: nil
                )

            case .cone:
                NumericInputField(
                    label: "底面の半径",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $radiusInput.numericOnly(),
                    errorMessage: nil
                )
                NumericInputField(
                    label: "高さ",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $heightInput.numericOnly(),
                    errorMessage: nil
                )

            case .sphere:
                NumericInputField(
                    label: "半径",
                    placeholder: "0",
                    unit: lengthUnit,
                    value: $radiusInput.numericOnly(),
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
        case "cm³": return "cm"
        case "mm³": return "mm"
        case "L": return "cm"
        default: return "m"
        }
    }

    // MARK: - Unit Selector

    private var unitSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("単位")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(units, id: \.self) { unit in
                        Button(action: {
                            HapticFeedback.selection()
                            selectedUnit = unit
                        }) {
                            Text(unit)
                                .font(.system(size: 14, weight: selectedUnit == unit ? .semibold : .regular))
                                .foregroundColor(selectedUnit == unit ? .white : .appText)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(selectedUnit == unit ? Color.indigo : Color.appSecondaryBackground)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Result Section

    private func resultSection(_ result: VolumeResult) -> some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(result.shapeType)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.appSecondaryText)

                    Spacer()
                }

                ResultDisplayView(
                    title: "体積",
                    value: String(format: "%.4f", result.volume),
                    unit: result.unit,
                    color: .indigo,
                    isLarge: true
                )

                // Lへの変換も表示
                if result.unit == "m³" {
                    let liters = result.volume * 1000
                    ResultDisplayView(
                        title: "リットル換算",
                        value: String(format: "%.2f", liters),
                        unit: "L",
                        color: .appText
                    )
                }

                Divider()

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
        case .rectangular:
            guard let width = widthInput.toDouble,
                  let height = heightInput.toDouble,
                  let depth = depthInput.toDouble else {
                errorMessage = "幅、高さ、奥行きを入力してください"
                return
            }
            result = engine.calculateRectangularVolume(width: width, height: height, depth: depth, unit: selectedUnit)

        case .cylinder:
            guard let radius = radiusInput.toDouble, let height = heightInput.toDouble else {
                errorMessage = "半径と高さを入力してください"
                return
            }
            result = engine.calculateCylinderVolume(radius: radius, height: height, unit: selectedUnit)

        case .cone:
            guard let radius = radiusInput.toDouble, let height = heightInput.toDouble else {
                errorMessage = "半径と高さを入力してください"
                return
            }
            result = engine.calculateConeVolume(radius: radius, height: height, unit: selectedUnit)

        case .sphere:
            guard let radius = radiusInput.toDouble else {
                errorMessage = "半径を入力してください"
                return
            }
            result = engine.calculateSphereVolume(radius: radius, unit: selectedUnit)
        }

        if result != nil {
            HapticFeedback.notification(.success)
        }
    }

    private func clearInputs() {
        widthInput = ""
        heightInput = ""
        depthInput = ""
        radiusInput = ""
        result = nil
        errorMessage = nil
    }

    private func saveToHistory() {
        guard let result = result else { return }

        let inputData = engine.encodeToJSON(result.dimensions)

        PersistenceController.shared.saveCalculation(
            type: .volume,
            title: "\(result.shapeType)の体積 \(result.formattedVolume)",
            inputData: inputData,
            resultData: engine.encodeToJSON(result),
            memo: memoText.isEmpty ? nil : memoText
        )

        memoText = ""
        HapticFeedback.notification(.success)
    }
}

#Preview {
    NavigationStack {
        VolumeCalculatorView()
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
