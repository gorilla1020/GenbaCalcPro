import SwiftUI
import PDFKit

// MARK: - PDF Export Service

final class PDFExportService {
    static let shared = PDFExportService()

    private init() {}

    // MARK: - PDF Generation

    func generatePDF(for history: CalculationHistory) -> Data? {
        let pageWidth: CGFloat = 595.2  // A4 width in points
        let pageHeight: CGFloat = 841.8 // A4 height in points
        let margin: CGFloat = 50

        let pdfMetaData = [
            kCGPDFContextCreator: "現場計算Pro",
            kCGPDFContextAuthor: "現場計算Pro",
            kCGPDFContextTitle: history.title ?? "計算結果"
        ]

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]

        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)

        let data = renderer.pdfData { context in
            context.beginPage()

            var yOffset: CGFloat = margin

            // ヘッダー
            yOffset = drawHeader(at: yOffset, pageWidth: pageWidth, margin: margin)

            // タイトル
            yOffset = drawTitle(history.title ?? "計算結果", at: yOffset, pageWidth: pageWidth, margin: margin)

            // 計算種別
            if let typeRaw = history.calculationType,
               let type = CalculationType(rawValue: typeRaw) {
                yOffset = drawSubtitle("計算種別: \(type.displayName)", at: yOffset, pageWidth: pageWidth, margin: margin)
            }

            // 日時
            if let date = history.createdAt {
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy年M月d日 H:mm"
                formatter.locale = Locale(identifier: "ja_JP")
                yOffset = drawSubtitle("計算日時: \(formatter.string(from: date))", at: yOffset, pageWidth: pageWidth, margin: margin)
            }

            yOffset += 20

            // 区切り線
            yOffset = drawDivider(at: yOffset, pageWidth: pageWidth, margin: margin)

            // 入力値セクション
            yOffset = drawSectionTitle("入力値", at: yOffset, pageWidth: pageWidth, margin: margin)

            if let inputData = history.inputData {
                yOffset = drawInputData(inputData, at: yOffset, pageWidth: pageWidth, margin: margin)
            }

            yOffset += 10

            // 計算結果セクション
            yOffset = drawSectionTitle("計算結果", at: yOffset, pageWidth: pageWidth, margin: margin)

            if let resultData = history.resultData,
               let typeRaw = history.calculationType,
               let type = CalculationType(rawValue: typeRaw) {
                yOffset = drawResultData(resultData, type: type, at: yOffset, pageWidth: pageWidth, margin: margin)
            }

            // メモ
            if let memo = history.memo, !memo.isEmpty {
                yOffset += 20
                yOffset = drawSectionTitle("メモ", at: yOffset, pageWidth: pageWidth, margin: margin)
                yOffset = drawMemo(memo, at: yOffset, pageWidth: pageWidth, margin: margin)
            }

            // フッター
            drawFooter(pageHeight: pageHeight, pageWidth: pageWidth, margin: margin)
        }

        return data
    }

    // MARK: - Drawing Methods

    private func drawHeader(at yOffset: CGFloat, pageWidth: CGFloat, margin: CGFloat) -> CGFloat {
        let headerText = "現場計算Pro - 計算結果報告書"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: UIColor.gray
        ]

        let textSize = headerText.size(withAttributes: attributes)
        let x = (pageWidth - textSize.width) / 2
        headerText.draw(at: CGPoint(x: x, y: yOffset), withAttributes: attributes)

        return yOffset + textSize.height + 20
    }

    private func drawTitle(_ title: String, at yOffset: CGFloat, pageWidth: CGFloat, margin: CGFloat) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 24, weight: .bold),
            .foregroundColor: UIColor.black
        ]

        let maxWidth = pageWidth - margin * 2
        let rect = CGRect(x: margin, y: yOffset, width: maxWidth, height: 100)
        title.draw(in: rect, withAttributes: attributes)

        let textSize = title.boundingRect(
            with: CGSize(width: maxWidth, height: .greatestFiniteMagnitude),
            options: .usesLineFragmentOrigin,
            attributes: attributes,
            context: nil
        )

        return yOffset + textSize.height + 10
    }

    private func drawSubtitle(_ text: String, at yOffset: CGFloat, pageWidth: CGFloat, margin: CGFloat) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: UIColor.darkGray
        ]

        text.draw(at: CGPoint(x: margin, y: yOffset), withAttributes: attributes)
        let textSize = text.size(withAttributes: attributes)

        return yOffset + textSize.height + 5
    }

    private func drawDivider(at yOffset: CGFloat, pageWidth: CGFloat, margin: CGFloat) -> CGFloat {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: margin, y: yOffset))
        path.addLine(to: CGPoint(x: pageWidth - margin, y: yOffset))
        UIColor.lightGray.setStroke()
        path.lineWidth = 0.5
        path.stroke()

        return yOffset + 20
    }

    private func drawSectionTitle(_ title: String, at yOffset: CGFloat, pageWidth: CGFloat, margin: CGFloat) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 16, weight: .semibold),
            .foregroundColor: UIColor(red: 1.0, green: 0.4, blue: 0.1, alpha: 1.0)
        ]

        title.draw(at: CGPoint(x: margin, y: yOffset), withAttributes: attributes)
        let textSize = title.size(withAttributes: attributes)

        return yOffset + textSize.height + 15
    }

    private func drawInputData(_ jsonString: String, at yOffset: CGFloat, pageWidth: CGFloat, margin: CGFloat) -> CGFloat {
        var currentY = yOffset

        guard let data = jsonString.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return currentY
        }

        let keyMapping: [String: String] = [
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
            "metric": "メートル法",
            "volume": "体積",
            "volumeUnit": "体積単位",
            "material": "材質",
            "幅": "幅",
            "高さ": "高さ",
            "底辺": "底辺",
            "半径": "半径",
            "上辺": "上辺",
            "下辺": "下辺",
            "奥行": "奥行"
        ]

        let labelAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: UIColor.darkGray
        ]

        let valueAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .medium),
            .foregroundColor: UIColor.black
        ]

        for (key, value) in json.sorted(by: { $0.key < $1.key }) {
            let displayKey = keyMapping[key] ?? key
            let displayValue = "\(value)"

            // ラベル
            "\(displayKey):".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)

            // 値
            displayValue.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: valueAttributes)

            currentY += 20
        }

        return currentY + 10
    }

    private func drawResultData(_ jsonString: String, type: CalculationType, at yOffset: CGFloat, pageWidth: CGFloat, margin: CGFloat) -> CGFloat {
        var currentY = yOffset

        let labelAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: UIColor.darkGray
        ]

        let valueAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 14, weight: .bold),
            .foregroundColor: UIColor.black
        ]

        let largeValueAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 20, weight: .bold),
            .foregroundColor: UIColor(red: 1.0, green: 0.4, blue: 0.1, alpha: 1.0)
        ]

        guard let data = jsonString.data(using: .utf8) else { return currentY }

        switch type.category {
        case .slope:
            if let result = try? JSONDecoder().decode(SlopeResult.self, from: data) {
                // メイン結果
                "角度:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                result.formattedAngle.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: largeValueAttributes)
                currentY += 30

                "勾配:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                result.slopeRatio.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: valueAttributes)
                currentY += 25

                "勾配率:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                result.formattedPercent.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: valueAttributes)
                currentY += 25

                "斜辺長:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                result.formattedHypotenuse.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: valueAttributes)
                currentY += 25
            }

        case .pitch:
            if let result = try? JSONDecoder().decode(PitchResult.self, from: data) {
                "等間隔:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                result.formattedSpacing.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: largeValueAttributes)
                currentY += 30

                "各位置:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                currentY += 20

                for (index, position) in result.formattedPositions.enumerated() {
                    "  位置\(index + 1): \(position)".draw(at: CGPoint(x: margin + 30, y: currentY), withAttributes: valueAttributes)
                    currentY += 20
                }
            }

        case .material:
            if let result = try? JSONDecoder().decode(MaterialMixResult.self, from: data) {
                result.mixType.draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                currentY += 25

                for material in result.materials {
                    "\(material.name):".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                    material.formattedAmount.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: valueAttributes)
                    currentY += 25
                }

                "合計:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                String(format: "%.2f", result.totalAmount).draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: valueAttributes)
                currentY += 25
            }

        case .unit:
            if let result = try? JSONDecoder().decode(UnitConversionResult.self, from: data) {
                result.formattedFrom.draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: valueAttributes)
                currentY += 25

                "↓".draw(at: CGPoint(x: margin + 100, y: currentY), withAttributes: labelAttributes)
                currentY += 25

                result.formattedTo.draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: largeValueAttributes)
                currentY += 30
            }

        case .measurement:
            if type == .area, let result = try? JSONDecoder().decode(AreaResult.self, from: data) {
                "形状:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                result.shapeType.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: valueAttributes)
                currentY += 25

                "面積:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                result.formattedArea.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: largeValueAttributes)
                currentY += 30
            } else if type == .volume, let result = try? JSONDecoder().decode(VolumeResult.self, from: data) {
                "形状:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                result.shapeType.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: valueAttributes)
                currentY += 25

                "体積:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                result.formattedVolume.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: largeValueAttributes)
                currentY += 30
            } else if type == .weight, let result = try? JSONDecoder().decode(WeightResult.self, from: data) {
                "材質:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                result.materialType.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: valueAttributes)
                currentY += 25

                "重量:".draw(at: CGPoint(x: margin + 20, y: currentY), withAttributes: labelAttributes)
                result.formattedWeight.draw(at: CGPoint(x: margin + 150, y: currentY), withAttributes: largeValueAttributes)
                currentY += 30
            }
        }

        return currentY
    }

    private func drawMemo(_ memo: String, at yOffset: CGFloat, pageWidth: CGFloat, margin: CGFloat) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: UIColor.darkGray
        ]

        let maxWidth = pageWidth - margin * 2 - 40
        let rect = CGRect(x: margin + 20, y: yOffset, width: maxWidth, height: 200)

        // 背景
        let bgRect = CGRect(x: margin + 10, y: yOffset - 5, width: maxWidth + 20, height: 100)
        UIColor(white: 0.95, alpha: 1.0).setFill()
        UIBezierPath(roundedRect: bgRect, cornerRadius: 8).fill()

        memo.draw(in: rect, withAttributes: attributes)

        let textSize = memo.boundingRect(
            with: CGSize(width: maxWidth, height: .greatestFiniteMagnitude),
            options: .usesLineFragmentOrigin,
            attributes: attributes,
            context: nil
        )

        return yOffset + max(textSize.height + 20, 50)
    }

    private func drawFooter(pageHeight: CGFloat, pageWidth: CGFloat, margin: CGFloat) {
        let footerText = "このドキュメントは現場計算Proで作成されました"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10, weight: .regular),
            .foregroundColor: UIColor.lightGray
        ]

        let textSize = footerText.size(withAttributes: attributes)
        let x = (pageWidth - textSize.width) / 2
        let y = pageHeight - margin + 10

        footerText.draw(at: CGPoint(x: x, y: y), withAttributes: attributes)
    }
}

// MARK: - PDF Share View

struct PDFShareView: View {
    let history: CalculationHistory
    @Environment(\.dismiss) private var dismiss

    @State private var pdfData: Data?
    @State private var showingShareSheet = false

    var body: some View {
        NavigationStack {
            Group {
                if let pdfData = pdfData {
                    PDFPreviewView(data: pdfData)
                } else {
                    ProgressView("PDF を作成中...")
                }
            }
            .navigationTitle("PDF プレビュー")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("閉じる") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    if pdfData != nil {
                        Button {
                            showingShareSheet = true
                        } label: {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingShareSheet) {
                if let pdfData = pdfData {
                    ShareSheet(items: [pdfData])
                }
            }
            .onAppear {
                generatePDF()
            }
        }
    }

    private func generatePDF() {
        DispatchQueue.global(qos: .userInitiated).async {
            let data = PDFExportService.shared.generatePDF(for: history)
            DispatchQueue.main.async {
                self.pdfData = data
            }
        }
    }
}

// MARK: - PDF Preview View

struct PDFPreviewView: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        pdfView.document = PDFDocument(data: data)
    }
}

// MARK: - Share Sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
