import SwiftUI

struct StairCalculatorView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    @State private var riserInput = ""
    @State private var treadInput = ""
    @State private var stepsInput = ""
    @State private var result: SlopeResult?
    @State private var errorMessage: String?
    @State private var showingSaveAlert = false
    @State private var memoText = ""

    private let engine = CalculationEngine.shared

    // 建築基準法の推奨値
    private let recommendedRiser = (min: 150.0, max: 230.0)
    private let recommendedTread = (min: 150.0, max: 300.0)

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 入力フィールド
                inputSection

                // 計算ボタン
                LargeButton(title: "計算する", icon: "equal", color: .slopeColor) {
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
        .navigationTitle("階段勾配計算")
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

    // MARK: - Input Section

    private var inputSection: some View {
        VStack(spacing: 16) {
            NumericInputField(
                label: "蹴上（けあげ）- 1段の高さ",
                placeholder: "例: 180",
                unit: "mm",
                value: $riserInput.numericOnly(),
                errorMessage: riserInput.isEmpty && errorMessage != nil ? "蹴上を入力してください" : nil
            )

            NumericInputField(
                label: "踏面（ふみづら）- 1段の奥行き",
                placeholder: "例: 250",
                unit: "mm",
                value: $treadInput.numericOnly(),
                errorMessage: treadInput.isEmpty && errorMessage != nil ? "踏面を入力してください" : nil
            )

            NumericInputField(
                label: "段数（任意）- 総高さ計算用",
                placeholder: "例: 14",
                unit: "段",
                value: $stepsInput.integerOnly(),
                errorMessage: nil
            )

            if let error = errorMessage {
                Text(error)
                    .font(.system(size: 13))
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .cardStyle()
    }

    // MARK: - Result Section

    private func resultSection(_ result: SlopeResult) -> some View {
        VStack(spacing: 16) {
            SlopeResultCard(result: result, color: .slopeColor)

            // 追加情報
            additionalInfo(result)

            // 安全性チェック
            safetyCheck(result)

            // 階段の視覚化
            StairVisualization(
                riser: result.rise,
                tread: result.run,
                steps: stepsInput.toInt ?? 3
            )
            .frame(height: 160)
            .cardStyle()

            // 履歴保存ボタン
            SecondaryButton(title: "履歴に保存", icon: "square.and.arrow.down") {
                showingSaveAlert = true
            }
        }
    }

    private func additionalInfo(_ result: SlopeResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let steps = stepsInput.toInt, steps > 0 {
                let totalHeight = result.rise * Double(steps)
                let totalRun = result.run * Double(steps)
                let totalSlope = result.hypotenuse * Double(steps)

                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("総高さ")
                            .font(.system(size: 12))
                            .foregroundColor(.appSecondaryText)
                        Text("\(Int(totalHeight)) mm")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                    }

                    Spacer()

                    VStack(alignment: .leading, spacing: 4) {
                        Text("水平距離")
                            .font(.system(size: 12))
                            .foregroundColor(.appSecondaryText)
                        Text("\(Int(totalRun)) mm")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                    }

                    Spacer()

                    VStack(alignment: .leading, spacing: 4) {
                        Text("斜辺長")
                            .font(.system(size: 12))
                            .foregroundColor(.appSecondaryText)
                        Text("\(Int(totalSlope)) mm")
                            .font(.system(size: 18, weight: .semibold, design: .rounded))
                    }
                }
            }

            // 2R+T の計算（階段の快適性指標）
            let twoRPlusT = 2 * result.rise + result.run
            HStack {
                Text("2R + T")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.appSecondaryText)

                Spacer()

                Text("\(Int(twoRPlusT)) mm")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundColor(twoRPlusT >= 550 && twoRPlusT <= 650 ? .green : .orange)

                Text(twoRPlusT >= 550 && twoRPlusT <= 650 ? "適正" : "要検討")
                    .font(.system(size: 12))
                    .foregroundColor(twoRPlusT >= 550 && twoRPlusT <= 650 ? .green : .orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        (twoRPlusT >= 550 && twoRPlusT <= 650 ? Color.green : Color.orange)
                            .opacity(0.1)
                    )
                    .cornerRadius(6)
            }

            Text("※ 快適な階段は 550〜650mm が目安")
                .font(.system(size: 11))
                .foregroundColor(.appSecondaryText)
        }
        .padding()
        .background(Color.appSecondaryBackground)
        .cornerRadius(12)
    }

    private func safetyCheck(_ result: SlopeResult) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("安全性チェック")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appSecondaryText)

            HStack(spacing: 12) {
                SafetyIndicator(
                    label: "蹴上",
                    value: result.rise,
                    isOK: result.rise >= recommendedRiser.min && result.rise <= recommendedRiser.max,
                    unit: "mm"
                )

                SafetyIndicator(
                    label: "踏面",
                    value: result.run,
                    isOK: result.run >= recommendedTread.min && result.run <= recommendedTread.max,
                    unit: "mm"
                )

                SafetyIndicator(
                    label: "勾配",
                    value: result.angleDegrees,
                    isOK: result.angleDegrees <= 45,
                    unit: "°"
                )
            }
        }
        .padding()
        .background(Color.appSecondaryBackground)
        .cornerRadius(12)
    }

    // MARK: - Reference Section

    private var referenceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("参考：建築基準法の基準")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appSecondaryText)

            VStack(alignment: .leading, spacing: 8) {
                ReferenceRow(label: "住宅", riser: "230以下", tread: "150以上")
                ReferenceRow(label: "共同住宅", riser: "220以下", tread: "210以上")
                ReferenceRow(label: "学校・事務所", riser: "180以下", tread: "260以上")
                ReferenceRow(label: "バリアフリー推奨", riser: "160以下", tread: "300以上")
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

        guard let riser = riserInput.toDouble else {
            errorMessage = "蹴上を入力してください"
            return
        }

        guard let tread = treadInput.toDouble else {
            errorMessage = "踏面を入力してください"
            return
        }

        var validation = engine.validatePositiveNumber(riser, fieldName: "蹴上")
        guard validation.isValid else {
            errorMessage = validation.errorMessage
            return
        }

        validation = engine.validatePositiveNumber(tread, fieldName: "踏面")
        guard validation.isValid else {
            errorMessage = validation.errorMessage
            return
        }

        result = engine.calculateStairSlope(riserHeight: riser, treadDepth: tread)

        if result != nil {
            HapticFeedback.notification(.success)
        }
    }

    private func saveToHistory() {
        guard let result = result else { return }

        let inputData = "{\"riser\": \(riserInput), \"tread\": \(treadInput), \"steps\": \"\(stepsInput)\"}"

        PersistenceController.shared.saveCalculation(
            type: .stairSlope,
            title: "階段勾配 \(result.formattedAngle)",
            inputData: inputData,
            resultData: engine.encodeToJSON(result),
            memo: memoText.isEmpty ? nil : memoText
        )

        memoText = ""
        HapticFeedback.notification(.success)
    }
}

// MARK: - Supporting Views

struct SafetyIndicator: View {
    let label: String
    let value: Double
    let isOK: Bool
    let unit: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: isOK ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 20))
                .foregroundColor(isOK ? .green : .orange)

            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.appSecondaryText)

            Text("\(Int(value))\(unit)")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.appText)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ReferenceRow: View {
    let label: String
    let riser: String
    let tread: String

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(.appText)
                .frame(width: 100, alignment: .leading)

            Spacer()

            Text("R: \(riser)mm")
                .font(.system(size: 12))
                .foregroundColor(.appSecondaryText)

            Text("T: \(tread)mm")
                .font(.system(size: 12))
                .foregroundColor(.appSecondaryText)
        }
    }
}

struct StairVisualization: View {
    let riser: Double
    let tread: Double
    let steps: Int

    var body: some View {
        GeometryReader { geometry in
            let displaySteps = min(steps, 5) // 最大5段まで表示
            let stepHeight = (geometry.size.height - 20) / CGFloat(displaySteps)
            let stepWidth = (geometry.size.width - 40) / CGFloat(displaySteps)

            Path { path in
                var currentX: CGFloat = 20
                var currentY = geometry.size.height - 10

                path.move(to: CGPoint(x: currentX, y: currentY))

                for _ in 0..<displaySteps {
                    // 垂直線（蹴上）
                    path.addLine(to: CGPoint(x: currentX, y: currentY - stepHeight))
                    currentY -= stepHeight

                    // 水平線（踏面）
                    path.addLine(to: CGPoint(x: currentX + stepWidth, y: currentY))
                    currentX += stepWidth
                }
            }
            .stroke(Color.slopeColor, lineWidth: 3)

            // 寸法表示
            VStack(alignment: .leading) {
                Text("R=\(Int(riser))mm")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.slopeColor)
                Text("T=\(Int(tread))mm")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.slopeColor)
            }
            .position(x: geometry.size.width - 50, y: 30)
        }
    }
}

#Preview {
    NavigationStack {
        StairCalculatorView()
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
