import SwiftUI

struct SlopeCalculatorView: View {
    enum InputMode: String, CaseIterable, Identifiable {
        case sunGrade = "寸勾配"
        case riseRun = "立上り/水平"
        case angle = "角度"

        var id: String { rawValue }
    }

    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    @State private var inputMode: InputMode = .sunGrade
    @State private var sunInput = ""
    @State private var riseInput = ""
    @State private var runInput = ""
    @State private var angleInput = ""
    @State private var result: SlopeResult?
    @State private var errorMessage: String?
    @State private var showingSaveAlert = false
    @State private var memoText = ""

    private let engine = CalculationEngine.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // 入力モード選択
                inputModeSelector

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
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle("屋根勾配計算")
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

    // MARK: - Input Mode Selector

    private var inputModeSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("入力方法")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            HStack(spacing: 8) {
                ForEach(InputMode.allCases) { mode in
                    Button(action: {
                        HapticFeedback.selection()
                        withAnimation(.easeInOut(duration: 0.2)) {
                            inputMode = mode
                            clearInputs()
                        }
                    }) {
                        Text(mode.rawValue)
                            .font(.system(size: 14, weight: inputMode == mode ? .semibold : .regular))
                            .foregroundColor(inputMode == mode ? .white : .appText)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(inputMode == mode ? Color.slopeColor : Color.appSecondaryBackground)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Input Section

    @ViewBuilder
    private var inputSection: some View {
        VStack(spacing: 16) {
            switch inputMode {
            case .sunGrade:
                NumericInputField(
                    label: "勾配（寸/尺）",
                    placeholder: "例: 3",
                    unit: "寸",
                    value: $sunInput.numericOnly(),
                    errorMessage: errorMessage
                )

                Text("※ 1尺（10寸）あたりの立上り寸数")
                    .font(.system(size: 13))
                    .foregroundColor(.appSecondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

            case .riseRun:
                NumericInputField(
                    label: "立上り（高さ）",
                    placeholder: "0",
                    unit: "",
                    value: $riseInput.numericOnly(),
                    errorMessage: riseInput.isEmpty && errorMessage != nil ? errorMessage : nil
                )

                NumericInputField(
                    label: "水平距離",
                    placeholder: "0",
                    unit: "",
                    value: $runInput.numericOnly(),
                    errorMessage: runInput.isEmpty && errorMessage != nil ? errorMessage : nil
                )

                Text("※ 任意の単位（mm, cm など）で入力可能")
                    .font(.system(size: 13))
                    .foregroundColor(.appSecondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

            case .angle:
                NumericInputField(
                    label: "角度",
                    placeholder: "0",
                    unit: "°",
                    value: $angleInput.numericOnly(),
                    errorMessage: errorMessage
                )

                Text("※ 0° 〜 90° の範囲で入力")
                    .font(.system(size: 13))
                    .foregroundColor(.appSecondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .cardStyle()
    }

    // MARK: - Result Section

    private func resultSection(_ result: SlopeResult) -> some View {
        VStack(spacing: 16) {
            SlopeResultCard(result: result, color: .slopeColor)

            // 勾配の視覚化
            SlopeVisualization(result: result)
                .frame(height: 120)
                .cardStyle()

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

        switch inputMode {
        case .sunGrade:
            guard let sun = sunInput.toDouble else {
                errorMessage = "勾配を入力してください"
                return
            }
            let validation = engine.validatePositiveNumber(sun, fieldName: "勾配")
            guard validation.isValid else {
                errorMessage = validation.errorMessage
                return
            }
            result = engine.calculateRoofSlope(sunPerShaku: sun)

        case .riseRun:
            guard let rise = riseInput.toDouble, let run = runInput.toDouble else {
                errorMessage = "立上りと水平距離を入力してください"
                return
            }
            var validation = engine.validatePositiveNumber(rise, fieldName: "立上り")
            guard validation.isValid else {
                errorMessage = validation.errorMessage
                return
            }
            validation = engine.validatePositiveNumber(run, fieldName: "水平距離")
            guard validation.isValid else {
                errorMessage = validation.errorMessage
                return
            }
            result = engine.calculateSlopeFromRiseRun(rise: rise, run: run)

        case .angle:
            guard let angle = angleInput.toDouble else {
                errorMessage = "角度を入力してください"
                return
            }
            let validation = engine.validateAngle(angle, fieldName: "角度")
            guard validation.isValid else {
                errorMessage = validation.errorMessage
                return
            }
            result = engine.calculateSlopeFromAngle(angleDegrees: angle)
        }

        if result != nil {
            HapticFeedback.notification(.success)
        }
    }

    private func clearInputs() {
        sunInput = ""
        riseInput = ""
        runInput = ""
        angleInput = ""
        result = nil
        errorMessage = nil
    }

    private func saveToHistory() {
        guard let result = result else { return }

        let inputData: String
        switch inputMode {
        case .sunGrade:
            inputData = "{\"mode\": \"sun\", \"sun\": \(sunInput)}"
        case .riseRun:
            inputData = "{\"mode\": \"riseRun\", \"rise\": \(riseInput), \"run\": \(runInput)}"
        case .angle:
            inputData = "{\"mode\": \"angle\", \"angle\": \(angleInput)}"
        }

        PersistenceController.shared.saveCalculation(
            type: .roofSlope,
            title: "屋根勾配 \(result.slopeRatio)",
            inputData: inputData,
            resultData: engine.encodeToJSON(result),
            memo: memoText.isEmpty ? nil : memoText
        )

        memoText = ""
        HapticFeedback.notification(.success)
    }
}

// MARK: - Slope Visualization

struct SlopeVisualization: View {
    let result: SlopeResult

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width - 40
            let height = geometry.size.height - 40
            let maxDimension = min(width, height * 2)

            // 角度に基づいてスケールを調整
            let scaledRun = maxDimension * 0.8
            let scaledRise = scaledRun * tan(result.angleDegrees * .pi / 180)

            let startX: CGFloat = 20
            let startY = geometry.size.height - 20

            Path { path in
                // 水平線
                path.move(to: CGPoint(x: startX, y: startY))
                path.addLine(to: CGPoint(x: startX + scaledRun, y: startY))

                // 垂直線
                path.addLine(to: CGPoint(x: startX + scaledRun, y: startY - scaledRise))

                // 斜辺
                path.addLine(to: CGPoint(x: startX, y: startY))
            }
            .stroke(Color.slopeColor, lineWidth: 3)

            // 角度の円弧
            Path { path in
                path.addArc(
                    center: CGPoint(x: startX, y: startY),
                    radius: 30,
                    startAngle: .degrees(0),
                    endAngle: .degrees(-result.angleDegrees),
                    clockwise: true
                )
            }
            .stroke(Color.slopeColor.opacity(0.5), lineWidth: 2)

            // 角度表示
            Text(result.formattedAngle)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.slopeColor)
                .position(x: startX + 50, y: startY - 15)
        }
    }
}

#Preview {
    NavigationStack {
        SlopeCalculatorView()
    }
    .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
