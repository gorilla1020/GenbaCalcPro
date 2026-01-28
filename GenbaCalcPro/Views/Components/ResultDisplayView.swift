import SwiftUI

struct ResultDisplayView: View {
    let title: String
    let value: String
    let unit: String
    var color: Color = .appPrimary
    var isLarge: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text(value)
                    .font(.system(size: isLarge ? 48 : 32, weight: .bold, design: .rounded))
                    .foregroundColor(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)

                Text(unit)
                    .font(.system(size: isLarge ? 24 : 18, weight: .medium))
                    .foregroundColor(.appSecondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title)")
        .accessibilityValue("\(value) \(unit)")
    }
}

struct ResultCard: View {
    let results: [(title: String, value: String, unit: String)]
    var primaryIndex: Int = 0
    var color: Color = .appPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(results.enumerated()), id: \.offset) { index, result in
                ResultDisplayView(
                    title: result.title,
                    value: result.value,
                    unit: result.unit,
                    color: index == primaryIndex ? color : .appText,
                    isLarge: index == primaryIndex
                )

                if index < results.count - 1 {
                    Divider()
                }
            }
        }
        .padding(20)
        .background(Color.appSecondaryBackground)
        .cornerRadius(16)
    }
}

struct SlopeResultCard: View {
    let result: SlopeResult
    var color: Color = .slopeColor

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // メイン結果: 角度
            ResultDisplayView(
                title: "角度",
                value: result.formattedAngle,
                unit: "",
                color: color,
                isLarge: true
            )

            Divider()

            // サブ結果
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ResultDisplayView(
                    title: "勾配",
                    value: result.slopeRatio,
                    unit: "",
                    color: .appText
                )

                ResultDisplayView(
                    title: "勾配率",
                    value: result.formattedPercent,
                    unit: "",
                    color: .appText
                )

                ResultDisplayView(
                    title: "斜辺長",
                    value: result.formattedHypotenuse,
                    unit: "",
                    color: .appText
                )

                ResultDisplayView(
                    title: "立上り/水平",
                    value: String(format: "%.1f/%.1f", result.rise, result.run),
                    unit: "",
                    color: .appText
                )
            }
        }
        .padding(20)
        .background(Color.appSecondaryBackground)
        .cornerRadius(16)
    }
}

struct PitchResultCard: View {
    let result: PitchResult
    var color: Color = .pitchColor

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // メイン結果: 間隔
            ResultDisplayView(
                title: "等間隔",
                value: result.formattedSpacing,
                unit: "",
                color: color,
                isLarge: true
            )

            Divider()

            // 位置リスト
            VStack(alignment: .leading, spacing: 12) {
                Text("各位置")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.appSecondaryText)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(Array(result.formattedPositions.enumerated()), id: \.offset) { index, position in
                            VStack(spacing: 4) {
                                Text("#\(index + 1)")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.appSecondaryText)

                                Text(position)
                                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                                    .foregroundColor(.appText)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(color.opacity(0.1))
                            .cornerRadius(8)
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(Color.appSecondaryBackground)
        .cornerRadius(16)
    }
}

struct MaterialResultCard: View {
    let result: MaterialMixResult
    var color: Color = .materialColor

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(result.mixType)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            ForEach(result.materials) { material in
                HStack {
                    Text(material.name)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.appText)

                    Spacer()

                    Text(material.formattedAmount)
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(color)
                }
                .padding(.vertical, 8)

                if material.id != result.materials.last?.id {
                    Divider()
                }
            }

            Divider()

            HStack {
                Text("合計")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.appSecondaryText)

                Spacer()

                Text(String(format: "%.2f", result.totalAmount))
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundColor(.appText)
            }
        }
        .padding(20)
        .background(Color.appSecondaryBackground)
        .cornerRadius(16)
    }
}

struct UnitConversionResultCard: View {
    let result: UnitConversionResult
    var color: Color = .unitColor

    var body: some View {
        VStack(spacing: 20) {
            // From
            VStack(spacing: 4) {
                Text(result.fromUnit)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.appSecondaryText)

                Text(String(format: "%.4f", result.fromValue))
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundColor(.appText)
            }

            Image(systemName: "arrow.down")
                .font(.system(size: 24, weight: .medium))
                .foregroundColor(color)

            // To
            VStack(spacing: 4) {
                Text(result.toUnit)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.appSecondaryText)

                Text(String(format: "%.4f", result.toValue))
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundColor(color)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(Color.appSecondaryBackground)
        .cornerRadius(16)
    }
}

// MARK: - Area Result Card

struct AreaResultCard: View {
    let result: AreaResult
    var color: Color = .cyan

    var body: some View {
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
                color: color,
                isLarge: true
            )

            Divider()

            ForEach(Array(result.dimensions.keys.sorted()), id: \.self) { key in
                if let value = result.dimensions[key] {
                    HStack {
                        Text(key)
                            .font(.system(size: 14))
                            .foregroundColor(.appSecondaryText)
                        Spacer()
                        Text(String(format: "%.2f", value))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.appText)
                    }
                }
            }
        }
        .padding(20)
        .background(Color.appSecondaryBackground)
        .cornerRadius(16)
    }
}

// MARK: - Volume Result Card

struct VolumeResultCard: View {
    let result: VolumeResult
    var color: Color = .indigo

    var body: some View {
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
                color: color,
                isLarge: true
            )

            Divider()

            ForEach(Array(result.dimensions.keys.sorted()), id: \.self) { key in
                if let value = result.dimensions[key] {
                    HStack {
                        Text(key)
                            .font(.system(size: 14))
                            .foregroundColor(.appSecondaryText)
                        Spacer()
                        Text(String(format: "%.2f", value))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.appText)
                    }
                }
            }
        }
        .padding(20)
        .background(Color.appSecondaryBackground)
        .cornerRadius(16)
    }
}

// MARK: - Weight Result Card

struct WeightResultCard: View {
    let result: WeightResult
    var color: Color = .brown

    var body: some View {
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
                color: color,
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
                    .foregroundColor(.appText)
            }
        }
        .padding(20)
        .background(Color.appSecondaryBackground)
        .cornerRadius(16)
    }
}

#Preview("Result Cards") {
    ScrollView {
        VStack(spacing: 20) {
            SlopeResultCard(result: SlopeResult(
                angleDegrees: 26.57,
                slopeRatio: "5寸勾配",
                rise: 5,
                run: 10,
                hypotenuse: 11.18,
                percentGrade: 50.0
            ))

            PitchResultCard(result: PitchResult(
                totalLength: 1000,
                divisions: 5,
                positions: [0, 250, 500, 750, 1000],
                spacing: 250
            ))

            MaterialResultCard(result: MaterialMixResult(
                materials: [
                    .init(name: "主剤", amount: 6.67, unit: "kg"),
                    .init(name: "硬化剤", amount: 3.33, unit: "kg")
                ],
                totalAmount: 10.0,
                mixType: "塗料(2:1)"
            ))

            UnitConversionResultCard(result: UnitConversionResult(
                fromValue: 1.0,
                fromUnit: "尺",
                toValue: 30.303,
                toUnit: "cm"
            ))

            AreaResultCard(result: AreaResult(
                shapeType: "長方形",
                dimensions: ["幅": 5.0, "高さ": 3.0],
                area: 15.0,
                unit: "m²"
            ))

            VolumeResultCard(result: VolumeResult(
                shapeType: "直方体",
                dimensions: ["幅": 2.0, "高さ": 3.0, "奥行": 4.0],
                volume: 24.0,
                unit: "m³"
            ))

            WeightResultCard(result: WeightResult(
                materialType: "鉄・鋼",
                volume: 100,
                volumeUnit: "cm³",
                density: 7850,
                weight: 0.785,
                weightUnit: "kg"
            ))
        }
        .padding()
    }
}
