import SwiftUI

struct PitchCalculatorView: View {
    enum CalculationMode: String, CaseIterable, Identifiable {
        case countToSpacing = "個数から間隔"
        case spacingToCount = "間隔から個数"

        var id: String { rawValue }
    }

    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    @State private var calculationMode: CalculationMode = .countToSpacing
    @State private var totalLengthInput = ""
    @State private var countInput = ""
    @State private var spacingInput = ""
    @State private var includeEnds = true
    @State private var result: PitchResult?
    @State private var errorMessage: String?
    @State private var showingSaveAlert = false
    @State private var memoText = ""

    private let engine = CalculationEngine.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 計算モード選択
                modeSelector

                // 入力フィールド
                inputSection

                // 両端オプション
                endOptionSection

                // 計算ボタン
                LargeButton(title: "計算する", icon: "equal", color: .pitchColor) {
                    calculate()
                }

                // 結果表示
                if let result = result {
                    resultSection(result)
                }

                // 使用例
                usageExamplesSection
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle("ピッチ間隔計算")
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

    // MARK: - Mode Selector

    private var modeSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("計算方法")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            HStack(spacing: 8) {
                ForEach(CalculationMode.allCases) { mode in
                    Button(action: {
                        HapticFeedback.selection()
                        withAnimation(.easeInOut(duration: 0.2)) {
                            calculationMode = mode
                            clearInputs()
                        }
                    }) {
                        Text(mode.rawValue)
                            .font(.system(size: 14, weight: calculationMode == mode ? .semibold : .regular))
                            .foregroundColor(calculationMode == mode ? .white : .appText)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(calculationMode == mode ? Color.pitchColor : Color.appSecondaryBackground)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Input Section

    private var inputSection: some View {
        VStack(spacing: 16) {
            NumericInputField(
                label: "全長",
                placeholder: "例: 1000",
                unit: "mm",
                value: $totalLengthInput.numericOnly(),
                errorMessage: totalLengthInput.isEmpty && errorMessage != nil ? "全長を入力してください" : nil
            )

            switch calculationMode {
            case .countToSpacing:
                IntegerInputField(
                    label: "配置数（ボルト穴、支柱などの数）",
                    placeholder: "例: 5",
                    unit: "個",
                    value: $countInput,
                    errorMessage: countInput.isEmpty && errorMessage != nil ? "配置数を入力してください" : nil
                )

            case .spacingToCount:
                NumericInputField(
                    label: "希望間隔",
                    placeholder: "例: 200",
                    unit: "mm",
                    value: $spacingInput.numericOnly(),
                    errorMessage: spacingInput.isEmpty && errorMessage != nil ? "希望間隔を入力してください" : nil
                )
            }

            if let error = errorMessage, !error.isEmpty {
                Text(error)
                    .font(.system(size: 13))
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .cardStyle()
    }

    // MARK: - End Option Section

    private var endOptionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("配置方法")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            HStack(spacing: 12) {
                OptionButton(
                    title: "両端を含む",
                    subtitle: "0, 間隔, 間隔×2, ..., 全長",
                    isSelected: includeEnds,
                    color: .pitchColor
                ) {
                    HapticFeedback.selection()
                    includeEnds = true
                    result = nil
                }

                OptionButton(
                    title: "両端を含まない",
                    subtitle: "間隔, 間隔×2, ...",
                    isSelected: !includeEnds,
                    color: .pitchColor
                ) {
                    HapticFeedback.selection()
                    includeEnds = false
                    result = nil
                }
            }
        }
    }

    // MARK: - Result Section

    private func resultSection(_ result: PitchResult) -> some View {
        VStack(spacing: 16) {
            PitchResultCard(result: result, color: .pitchColor)

            // ビジュアライゼーション
            PitchVisualization(result: result)
                .frame(height: 80)
                .cardStyle()

            // 位置リスト（コピー可能）
            positionListSection(result)

            // 履歴保存ボタン
            SecondaryButton(title: "履歴に保存", icon: "square.and.arrow.down") {
                showingSaveAlert = true
            }
        }
    }

    private func positionListSection(_ result: PitchResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("位置一覧")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.appSecondaryText)

                Spacer()

                Button(action: {
                    copyPositionsToClipboard(result)
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.on.doc")
                        Text("コピー")
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.pitchColor)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(result.positions.enumerated()), id: \.offset) { index, position in
                    HStack {
                        Text("位置 \(index + 1)")
                            .font(.system(size: 14))
                            .foregroundColor(.appSecondaryText)
                            .frame(width: 60, alignment: .leading)

                        Spacer()

                        Text(String(format: "%.2f", position))
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.appText)

                        Text("mm")
                            .font(.system(size: 14))
                            .foregroundColor(.appSecondaryText)
                    }
                    .padding(.vertical, 4)

                    if index < result.positions.count - 1 {
                        Divider()
                    }
                }
            }
        }
        .padding()
        .background(Color.appSecondaryBackground)
        .cornerRadius(12)
    }

    // MARK: - Usage Examples Section

    private var usageExamplesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("活用例")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appSecondaryText)

            VStack(alignment: .leading, spacing: 8) {
                UsageExampleRow(icon: "circle.grid.2x2", text: "ボルト穴の等間隔配置")
                UsageExampleRow(icon: "square.split.1x2", text: "フェンス支柱の間隔計算")
                UsageExampleRow(icon: "line.horizontal.3", text: "棚板の取り付け位置")
                UsageExampleRow(icon: "rectangle.split.3x1", text: "タイル割付の計算")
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

        guard let totalLength = totalLengthInput.toDouble else {
            errorMessage = "全長を入力してください"
            return
        }

        let validation = engine.validatePositiveNumber(totalLength, fieldName: "全長")
        guard validation.isValid else {
            errorMessage = validation.errorMessage
            return
        }

        switch calculationMode {
        case .countToSpacing:
            guard let count = countInput.toInt else {
                errorMessage = "配置数を入力してください"
                return
            }
            let countValidation = engine.validatePositiveInteger(count, fieldName: "配置数")
            guard countValidation.isValid else {
                errorMessage = countValidation.errorMessage
                return
            }
            result = engine.calculatePitch(totalLength: totalLength, count: count, includeEnds: includeEnds)

        case .spacingToCount:
            guard let spacing = spacingInput.toDouble else {
                errorMessage = "希望間隔を入力してください"
                return
            }
            let spacingValidation = engine.validatePositiveNumber(spacing, fieldName: "希望間隔")
            guard spacingValidation.isValid else {
                errorMessage = spacingValidation.errorMessage
                return
            }
            result = engine.calculateCountFromSpacing(totalLength: totalLength, desiredSpacing: spacing, includeEnds: includeEnds)
        }

        if result != nil {
            HapticFeedback.notification(.success)
        }
    }

    private func clearInputs() {
        countInput = ""
        spacingInput = ""
        result = nil
        errorMessage = nil
    }

    private func copyPositionsToClipboard(_ result: PitchResult) {
        let text = result.positions.enumerated()
            .map { "位置\($0.offset + 1): \(String(format: "%.2f", $0.element))mm" }
            .joined(separator: "\n")

        UIPasteboard.general.string = text
        HapticFeedback.notification(.success)
    }

    private func saveToHistory() {
        guard let result = result else { return }

        let inputData = "{\"totalLength\": \(totalLengthInput), \"count\": \"\(countInput)\", \"spacing\": \"\(spacingInput)\", \"includeEnds\": \(includeEnds)}"

        PersistenceController.shared.saveCalculation(
            type: .pitch,
            title: "ピッチ \(result.formattedSpacing)mm間隔",
            inputData: inputData,
            resultData: engine.encodeToJSON(result),
            memo: memoText.isEmpty ? nil : memoText
        )

        memoText = ""
        HapticFeedback.notification(.success)
    }
}

// MARK: - Supporting Views

struct OptionButton: View {
    let title: String
    let subtitle: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .white : .appText)

                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(isSelected ? .white.opacity(0.8) : .appSecondaryText)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? color : Color.appSecondaryBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? color : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

struct UsageExampleRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(.pitchColor)
                .frame(width: 24)

            Text(text)
                .font(.system(size: 13))
                .foregroundColor(.appText)
        }
    }
}

struct PitchVisualization: View {
    let result: PitchResult

    var body: some View {
        GeometryReader { geometry in
            let padding: CGFloat = 30
            let usableWidth = geometry.size.width - padding * 2
            let scale = result.totalLength > 0 ? usableWidth / result.totalLength : 1

            ZStack {
                // ベースライン
                Path { path in
                    path.move(to: CGPoint(x: padding, y: geometry.size.height / 2))
                    path.addLine(to: CGPoint(x: geometry.size.width - padding, y: geometry.size.height / 2))
                }
                .stroke(Color.appSecondaryText.opacity(0.3), lineWidth: 2)

                // 位置マーカー
                ForEach(Array(result.positions.enumerated()), id: \.offset) { index, position in
                    let x = padding + position * scale

                    Circle()
                        .fill(Color.pitchColor)
                        .frame(width: 12, height: 12)
                        .position(x: x, y: geometry.size.height / 2)

                    Text("\(index + 1)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.pitchColor)
                        .position(x: x, y: geometry.size.height / 2 + 20)
                }

                // 間隔表示
                if result.positions.count >= 2 {
                    let x1 = padding + result.positions[0] * scale
                    let x2 = padding + result.positions[1] * scale

                    // 間隔の矢印
                    Path { path in
                        path.move(to: CGPoint(x: x1, y: geometry.size.height / 2 - 20))
                        path.addLine(to: CGPoint(x: x2, y: geometry.size.height / 2 - 20))
                    }
                    .stroke(Color.pitchColor, lineWidth: 1)

                    Text(result.formattedSpacing)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.pitchColor)
                        .position(x: (x1 + x2) / 2, y: geometry.size.height / 2 - 35)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        PitchCalculatorView()
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
