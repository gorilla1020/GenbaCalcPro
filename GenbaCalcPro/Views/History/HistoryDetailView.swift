import SwiftUI
import CoreData

struct HistoryDetailView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss

    let history: CalculationHistory

    @State private var memoText: String = ""
    @State private var isEditingMemo = false
    @State private var showingPDFPreview = false
    @FocusState private var isMemoFocused: Bool

    private let engine = CalculationEngine.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // ヘッダー
                    headerSection

                    // 計算結果
                    resultSection

                    // 入力値
                    inputSection

                    // メモ
                    memoSection

                    // 日時情報
                    dateSection

                    // アクションボタン
                    actionButtons
                }
                .padding()
            }
            .background(Color.appBackground)
            .navigationTitle("計算詳細")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("閉じる") {
                        saveMemoIfNeeded()
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: shareText) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
            .onAppear {
                memoText = history.memo ?? ""
            }
            .sheet(isPresented: $showingPDFPreview) {
                PDFShareView(history: history)
            }
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        VStack(spacing: 12) {
            // PDF出力ボタン
            LargeButton(title: "PDFで出力", icon: "doc.fill", color: .red) {
                showingPDFPreview = true
            }

            // コピーボタン
            SecondaryButton(title: "結果をコピー", icon: "doc.on.doc") {
                UIPasteboard.general.string = shareText
                HapticFeedback.notification(.success)
            }
        }
    }

    // MARK: - Header Section

    private var headerSection: some View {
        HStack(spacing: 16) {
            if let type = calculationType {
                Image(systemName: type.iconName)
                    .font(.system(size: 28))
                    .foregroundColor(.white)
                    .frame(width: 60, height: 60)
                    .background(categoryColor)
                    .cornerRadius(14)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(history.title ?? "計算結果")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.appText)

                if let type = calculationType {
                    Text(type.displayName)
                        .font(.system(size: 14))
                        .foregroundColor(.appSecondaryText)
                }
            }

            Spacer()
        }
        .padding()
        .background(Color.appSecondaryBackground)
        .cornerRadius(16)
    }

    // MARK: - Result Section

    @ViewBuilder
    private var resultSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("計算結果")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appSecondaryText)

            if let type = calculationType {
                resultContent(for: type)
            } else {
                Text("結果を表示できません")
                    .foregroundColor(.appSecondaryText)
            }
        }
    }

    @ViewBuilder
    private func resultContent(for type: CalculationType) -> some View {
        switch type.category {
        case .slope:
            if let result: SlopeResult = decodeResult() {
                SlopeResultCard(result: result, color: categoryColor)
            }

        case .pitch:
            if let result: PitchResult = decodeResult() {
                PitchResultCard(result: result, color: categoryColor)
            }

        case .material:
            if let result: MaterialMixResult = decodeResult() {
                MaterialResultCard(result: result, color: categoryColor)
            }

        case .unit:
            if let result: UnitConversionResult = decodeResult() {
                UnitConversionResultCard(result: result, color: categoryColor)
            }

        case .measurement:
            measurementResultContent(for: type)
        }
    }

    @ViewBuilder
    private func measurementResultContent(for type: CalculationType) -> some View {
        switch type {
        case .area:
            if let result: AreaResult = decodeResult() {
                AreaResultCard(result: result, color: categoryColor)
            }
        case .volume:
            if let result: VolumeResult = decodeResult() {
                VolumeResultCard(result: result, color: categoryColor)
            }
        case .weight:
            if let result: WeightResult = decodeResult() {
                WeightResultCard(result: result, color: categoryColor)
            }
        default:
            EmptyView()
        }
    }

    // MARK: - Input Section

    private var inputSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("入力値")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appSecondaryText)

            if let inputData = history.inputData,
               let data = inputData.data(using: .utf8),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(json.keys.sorted()), id: \.self) { key in
                        if let value = json[key] {
                            HStack {
                                Text(localizedKeyName(key))
                                    .font(.system(size: 14))
                                    .foregroundColor(.appSecondaryText)

                                Spacer()

                                Text("\(String(describing: value))")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.appText)
                            }
                        }
                    }
                }
                .padding()
                .background(Color.appSecondaryBackground)
                .cornerRadius(12)
            }
        }
    }

    // MARK: - Memo Section

    private var memoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("メモ")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.appSecondaryText)

                Spacer()

                if !isEditingMemo && !memoText.isEmpty {
                    Button("編集") {
                        isEditingMemo = true
                        isMemoFocused = true
                    }
                    .font(.system(size: 14))
                }
            }

            if isEditingMemo {
                VStack(spacing: 12) {
                    TextEditor(text: $memoText)
                        .font(.system(size: 15))
                        .frame(minHeight: 100)
                        .padding(8)
                        .background(Color.appSecondaryBackground)
                        .cornerRadius(12)
                        .focused($isMemoFocused)

                    HStack {
                        Button("キャンセル") {
                            memoText = history.memo ?? ""
                            isEditingMemo = false
                        }
                        .foregroundColor(.appSecondaryText)

                        Spacer()

                        Button("保存") {
                            saveMemo()
                            isEditingMemo = false
                        }
                        .fontWeight(.semibold)
                    }
                }
            } else if memoText.isEmpty {
                Button {
                    isEditingMemo = true
                    isMemoFocused = true
                } label: {
                    HStack {
                        Image(systemName: "plus.circle")
                        Text("メモを追加")
                    }
                    .font(.system(size: 14))
                    .foregroundColor(.appPrimary)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.appPrimary.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [5]))
                    )
                }
            } else {
                Text(memoText)
                    .font(.system(size: 15))
                    .foregroundColor(.appText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color.appSecondaryBackground)
                    .cornerRadius(12)
            }
        }
    }

    // MARK: - Date Section

    private var dateSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("計算日時")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.appSecondaryText)

            if let date = history.createdAt {
                Text(date.japaneseFormatted)
                    .font(.system(size: 15))
                    .foregroundColor(.appText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.appSecondaryBackground)
        .cornerRadius(12)
    }

    // MARK: - Helpers

    private var calculationType: CalculationType? {
        guard let rawValue = history.calculationType else { return nil }
        return CalculationType(rawValue: rawValue)
    }

    private var categoryColor: Color {
        guard let type = calculationType else { return .gray }
        switch type.category {
        case .slope: return .slopeColor
        case .pitch: return .pitchColor
        case .material: return .materialColor
        case .unit: return .unitColor
        case .measurement: return .cyan
        }
    }

    private func decodeResult<T: Decodable>() -> T? {
        guard let resultData = history.resultData else { return nil }
        return engine.decodeFromJSON(resultData, as: T.self)
    }

    private var shareText: String {
        var text = "【\(history.title ?? "計算結果")】\n"

        if let type = calculationType {
            text += "種類: \(type.displayName)\n"
        }

        if let date = history.createdAt {
            text += "日時: \(date.japaneseFormatted)\n"
        }

        if let memo = history.memo, !memo.isEmpty {
            text += "メモ: \(memo)\n"
        }

        text += "\n現場計算Proで計算"

        return text
    }

    private func localizedKeyName(_ key: String) -> String {
        let mapping: [String: String] = [
            "sun": "勾配（寸）",
            "rise": "立上り",
            "run": "水平距離",
            "angle": "角度",
            "mode": "入力方法",
            "riser": "蹴上",
            "tread": "踏面",
            "steps": "段数",
            "totalLength": "全長",
            "count": "分割数",
            "spacing": "間隔",
            "includeEnds": "両端を含む",
            "amount": "必要量",
            "unit": "単位",
            "ratio": "配合比",
            "shakkan": "尺貫法",
            "metric": "メートル法"
        ]
        return mapping[key] ?? key
    }

    private func saveMemo() {
        history.memo = memoText.isEmpty ? nil : memoText

        do {
            try viewContext.save()
        } catch {
            print("Failed to save memo: \(error)")
        }
    }

    private func saveMemoIfNeeded() {
        if history.memo != memoText {
            saveMemo()
        }
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let history = CalculationHistory(context: context)
    history.id = UUID()
    history.calculationType = "roof_slope"
    history.title = "屋根勾配 5寸勾配"
    history.inputData = "{\"mode\": \"sun\", \"sun\": 5}"
    history.resultData = """
    {"angleDegrees": 26.57, "slopeRatio": "5寸勾配", "rise": 5, "run": 10, "hypotenuse": 11.18, "percentGrade": 50.0}
    """
    history.memo = "現場Aの屋根作業用"
    history.createdAt = Date()

    return HistoryDetailView(history: history)
        .environment(\.managedObjectContext, context)
}
