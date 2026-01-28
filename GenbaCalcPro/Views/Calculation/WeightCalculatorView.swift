import SwiftUI

struct WeightCalculatorView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    @State private var volumeInput = ""
    @State private var selectedVolumeUnit = "cm³"
    @State private var selectedMaterial: MaterialDensity = .steel
    @State private var result: WeightResult?
    @State private var errorMessage: String?
    @State private var showingSaveAlert = false
    @State private var memoText = ""

    private let engine = CalculationEngine.shared
    private let volumeUnits = ["m³", "cm³", "mm³", "L"]

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 材質選択
                materialSelector

                // 体積入力
                volumeInputSection

                // 計算ボタン
                LargeButton(title: "計算する", icon: "equal", color: .brown) {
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
        .navigationTitle("重量計算")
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

    // MARK: - Material Selector

    private var materialSelector: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("材質を選択")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            VStack(spacing: 8) {
                ForEach(MaterialDensity.allCases) { material in
                    MaterialButton(
                        material: material,
                        isSelected: selectedMaterial == material,
                        color: .brown
                    ) {
                        HapticFeedback.selection()
                        selectedMaterial = material
                        result = nil
                    }
                }
            }
        }
    }

    // MARK: - Volume Input Section

    private var volumeInputSection: some View {
        VStack(spacing: 16) {
            NumericInputField(
                label: "体積",
                placeholder: "例: 100",
                unit: selectedVolumeUnit,
                value: $volumeInput.numericOnly(),
                errorMessage: errorMessage
            )

            // 単位選択
            VStack(alignment: .leading, spacing: 8) {
                Text("体積の単位")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.appSecondaryText)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(volumeUnits, id: \.self) { unit in
                            Button(action: {
                                HapticFeedback.selection()
                                selectedVolumeUnit = unit
                            }) {
                                Text(unit)
                                    .font(.system(size: 14, weight: selectedVolumeUnit == unit ? .semibold : .regular))
                                    .foregroundColor(selectedVolumeUnit == unit ? .white : .appText)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8)
                                            .fill(selectedVolumeUnit == unit ? Color.brown : Color.appSecondaryBackground)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .cardStyle()
    }

    // MARK: - Result Section

    private func resultSection(_ result: WeightResult) -> some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(result.materialType)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.appSecondaryText)

                    Spacer()

                    Text("密度: \(Int(result.density)) kg/m³")
                        .font(.system(size: 12))
                        .foregroundColor(.appSecondaryText)
                }

                ResultDisplayView(
                    title: "重量",
                    value: String(format: "%.2f", result.weight),
                    unit: result.weightUnit,
                    color: .brown,
                    isLarge: true
                )

                Divider()

                HStack {
                    Text("体積")
                        .font(.system(size: 14))
                        .foregroundColor(.appSecondaryText)
                    Spacer()
                    Text(result.formattedVolume)
                        .font(.system(size: 14, weight: .medium))
                }

                // 他の単位での表示
                if result.weightUnit != "kg" {
                    kgConversionView(for: result)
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

    private func kgConversionView(for result: WeightResult) -> some View {
        let weightInKg: Double = {
            switch result.weightUnit {
            case "t":
                return result.weight * 1000
            case "g":
                return result.weight / 1000
            default:
                return result.weight
            }
        }()

        return HStack {
            Text("kg換算")
                .font(.system(size: 14))
                .foregroundColor(.appSecondaryText)
            Spacer()
            Text(String(format: "%.2f kg", weightInKg))
                .font(.system(size: 14, weight: .medium))
        }
    }

    // MARK: - Reference Section

    private var referenceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("材質の密度一覧")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appSecondaryText)

            VStack(spacing: 8) {
                ForEach(MaterialDensity.allCases) { material in
                    HStack {
                        Text(material.rawValue)
                            .font(.system(size: 13))
                            .foregroundColor(.appText)
                        Spacer()
                        Text("\(Int(material.density)) kg/m³")
                            .font(.system(size: 13))
                            .foregroundColor(.appSecondaryText)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .padding()
        .background(Color.appSecondaryBackground)
        .cornerRadius(12)
    }

    // MARK: - Calculation

    private func calculate() {
        hideKeyboard()
        errorMessage = nil

        guard let volume = volumeInput.toDouble else {
            errorMessage = "体積を入力してください"
            return
        }

        let validation = engine.validatePositiveNumber(volume, fieldName: "体積")
        guard validation.isValid else {
            errorMessage = validation.errorMessage
            return
        }

        result = engine.calculateWeight(
            volume: volume,
            volumeUnit: selectedVolumeUnit,
            material: selectedMaterial
        )

        if result != nil {
            HapticFeedback.notification(.success)
        }
    }

    private func saveToHistory() {
        guard let result = result else { return }

        let inputData = "{\"volume\": \(volumeInput), \"volumeUnit\": \"\(selectedVolumeUnit)\", \"material\": \"\(selectedMaterial.rawValue)\"}"

        PersistenceController.shared.saveCalculation(
            type: .weight,
            title: "\(result.materialType)の重量 \(result.formattedWeight)",
            inputData: inputData,
            resultData: engine.encodeToJSON(result),
            memo: memoText.isEmpty ? nil : memoText
        )

        memoText = ""
        HapticFeedback.notification(.success)
    }
}

// MARK: - Material Button

struct MaterialButton: View {
    let material: MaterialDensity
    let isSelected: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(material.rawValue)
                        .font(.system(size: 15, weight: isSelected ? .semibold : .regular))
                        .foregroundColor(isSelected ? .white : .appText)

                    Text("\(Int(material.density)) kg/m³")
                        .font(.system(size: 12))
                        .foregroundColor(isSelected ? .white.opacity(0.8) : .appSecondaryText)
                }

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.white)
                }
            }
            .padding()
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
        WeightCalculatorView()
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
