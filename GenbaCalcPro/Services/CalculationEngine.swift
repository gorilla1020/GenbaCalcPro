import Foundation

// MARK: - Calculation Engine

final class CalculationEngine {
    static let shared = CalculationEngine()

    private init() {}

    // MARK: - Slope Calculations

    /// 屋根勾配計算（寸/尺から角度を計算）
    /// - Parameters:
    ///   - sunPerShaku: 1尺あたりの寸数（勾配）
    /// - Returns: 勾配計算結果
    func calculateRoofSlope(sunPerShaku: Double) -> SlopeResult {
        // 勾配 = 寸/尺、つまり rise/run = sun/10 (1尺=10寸)
        let rise = sunPerShaku
        let run: Double = 10.0

        return calculateSlopeFromRiseRun(rise: rise, run: run)
    }

    /// 任意のRise/Runから勾配を計算
    func calculateSlopeFromRiseRun(rise: Double, run: Double) -> SlopeResult {
        let angleRadians = atan(rise / run)
        let angleDegrees = angleRadians * 180.0 / .pi
        let hypotenuse = sqrt(rise * rise + run * run)
        let percentGrade = (rise / run) * 100.0

        // 寸勾配表記を生成
        let sunGrade = (rise / run) * 10.0
        let slopeRatio: String
        if sunGrade == floor(sunGrade) {
            slopeRatio = "\(Int(sunGrade))寸勾配"
        } else {
            slopeRatio = String(format: "%.1f寸勾配", sunGrade)
        }

        return SlopeResult(
            angleDegrees: angleDegrees,
            slopeRatio: slopeRatio,
            rise: rise,
            run: run,
            hypotenuse: hypotenuse,
            percentGrade: percentGrade
        )
    }

    /// 階段勾配計算（蹴上/踏面から角度を計算）
    /// - Parameters:
    ///   - riserHeight: 蹴上（mm）
    ///   - treadDepth: 踏面（mm）
    /// - Returns: 勾配計算結果
    func calculateStairSlope(riserHeight: Double, treadDepth: Double) -> SlopeResult {
        let angleRadians = atan(riserHeight / treadDepth)
        let angleDegrees = angleRadians * 180.0 / .pi
        let hypotenuse = sqrt(riserHeight * riserHeight + treadDepth * treadDepth)
        let percentGrade = (riserHeight / treadDepth) * 100.0

        // 階段の場合は蹴上/踏面比率を表示
        let slopeRatio = String(format: "蹴上%.0f/踏面%.0f", riserHeight, treadDepth)

        return SlopeResult(
            angleDegrees: angleDegrees,
            slopeRatio: slopeRatio,
            rise: riserHeight,
            run: treadDepth,
            hypotenuse: hypotenuse,
            percentGrade: percentGrade
        )
    }

    /// 角度から勾配を逆算
    func calculateSlopeFromAngle(angleDegrees: Double, run: Double = 10.0) -> SlopeResult {
        let angleRadians = angleDegrees * .pi / 180.0
        let rise = run * tan(angleRadians)
        let hypotenuse = run / cos(angleRadians)
        let percentGrade = (rise / run) * 100.0

        let sunGrade = (rise / run) * 10.0
        let slopeRatio: String
        if sunGrade == floor(sunGrade) {
            slopeRatio = "\(Int(sunGrade))寸勾配"
        } else {
            slopeRatio = String(format: "%.1f寸勾配", sunGrade)
        }

        return SlopeResult(
            angleDegrees: angleDegrees,
            slopeRatio: slopeRatio,
            rise: rise,
            run: run,
            hypotenuse: hypotenuse,
            percentGrade: percentGrade
        )
    }

    // MARK: - Pitch Calculations

    /// ピッチ間隔計算
    /// - Parameters:
    ///   - totalLength: 全長
    ///   - count: 分割数（穴の数など）
    ///   - includeEnds: 両端を含むかどうか
    /// - Returns: ピッチ計算結果
    func calculatePitch(totalLength: Double, count: Int, includeEnds: Bool = true) -> PitchResult {
        guard count > 0 else {
            return PitchResult(totalLength: totalLength, divisions: 0, positions: [], spacing: 0)
        }

        var positions: [Double] = []
        let spacing: Double
        let divisions: Int

        if includeEnds {
            // 両端を含む場合: 間隔数 = 個数 - 1
            if count == 1 {
                positions = [totalLength / 2]
                spacing = totalLength
            } else {
                divisions = count - 1
                spacing = totalLength / Double(divisions)
                for i in 0..<count {
                    positions.append(Double(i) * spacing)
                }
            }
        } else {
            // 両端を含まない場合: 間隔数 = 個数 + 1
            divisions = count + 1
            spacing = totalLength / Double(divisions)
            for i in 1...count {
                positions.append(Double(i) * spacing)
            }
        }

        return PitchResult(
            totalLength: totalLength,
            divisions: count,
            positions: positions,
            spacing: spacing
        )
    }

    /// 間隔から個数を計算
    func calculateCountFromSpacing(totalLength: Double, desiredSpacing: Double, includeEnds: Bool = true) -> PitchResult {
        guard desiredSpacing > 0 else {
            return PitchResult(totalLength: totalLength, divisions: 0, positions: [], spacing: 0)
        }

        let count: Int
        if includeEnds {
            count = Int(totalLength / desiredSpacing) + 1
        } else {
            count = Int(totalLength / desiredSpacing) - 1
        }

        return calculatePitch(totalLength: totalLength, count: max(1, count), includeEnds: includeEnds)
    }

    // MARK: - Material Mix Calculations

    /// 塗料配合計算
    func calculatePaintMix(totalAmount: Double, ratio: PaintMixRatio, unit: String = "kg") -> MaterialMixResult {
        let totalParts = ratio.mainRatio + ratio.hardenerRatio
        let partSize = totalAmount / totalParts

        let mainAmount = partSize * ratio.mainRatio
        let hardenerAmount = partSize * ratio.hardenerRatio

        let materials = [
            MaterialMixResult.MaterialAmount(name: "主剤", amount: mainAmount, unit: unit),
            MaterialMixResult.MaterialAmount(name: "硬化剤", amount: hardenerAmount, unit: unit)
        ]

        return MaterialMixResult(
            materials: materials,
            totalAmount: totalAmount,
            mixType: "塗料(\(ratio.rawValue))"
        )
    }

    /// コンクリート配合計算
    func calculateConcreteMix(totalVolume: Double, ratio: ConcreteMixRatio, unit: String = "L") -> MaterialMixResult {
        let totalParts = ratio.cement + ratio.sand + ratio.gravel
        let partSize = totalVolume / totalParts

        let cementAmount = partSize * ratio.cement
        let sandAmount = partSize * ratio.sand
        let gravelAmount = partSize * ratio.gravel

        let materials = [
            MaterialMixResult.MaterialAmount(name: "セメント", amount: cementAmount, unit: unit),
            MaterialMixResult.MaterialAmount(name: "砂", amount: sandAmount, unit: unit),
            MaterialMixResult.MaterialAmount(name: "砂利", amount: gravelAmount, unit: unit)
        ]

        return MaterialMixResult(
            materials: materials,
            totalAmount: totalVolume,
            mixType: ratio.displayName
        )
    }

    /// モルタル配合計算
    func calculateMortarMix(totalVolume: Double, ratio: MortarMixRatio, unit: String = "L") -> MaterialMixResult {
        let totalParts = ratio.cement + ratio.sand
        let partSize = totalVolume / totalParts

        let cementAmount = partSize * ratio.cement
        let sandAmount = partSize * ratio.sand

        let materials = [
            MaterialMixResult.MaterialAmount(name: "セメント", amount: cementAmount, unit: unit),
            MaterialMixResult.MaterialAmount(name: "砂", amount: sandAmount, unit: unit)
        ]

        return MaterialMixResult(
            materials: materials,
            totalAmount: totalVolume,
            mixType: ratio.displayName
        )
    }

    // MARK: - Unit Conversions

    // 尺貫法の定数
    private let shakuToCm: Double = 30.303  // 1尺 = 30.303cm
    private let sunToMm: Double = 30.303    // 1寸 = 30.303mm (1尺の1/10)
    private let tsuboToSqm: Double = 3.30579 // 1坪 = 3.30579m²

    /// 尺 → cm 変換
    func shakuToCentimeters(_ shaku: Double) -> UnitConversionResult {
        let cm = shaku * shakuToCm
        return UnitConversionResult(fromValue: shaku, fromUnit: "尺", toValue: cm, toUnit: "cm")
    }

    /// cm → 尺 変換
    func centimetersToShaku(_ cm: Double) -> UnitConversionResult {
        let shaku = cm / shakuToCm
        return UnitConversionResult(fromValue: cm, fromUnit: "cm", toValue: shaku, toUnit: "尺")
    }

    /// 寸 → mm 変換
    func sunToMillimeters(_ sun: Double) -> UnitConversionResult {
        let mm = sun * sunToMm
        return UnitConversionResult(fromValue: sun, fromUnit: "寸", toValue: mm, toUnit: "mm")
    }

    /// mm → 寸 変換
    func millimetersToSun(_ mm: Double) -> UnitConversionResult {
        let sun = mm / sunToMm
        return UnitConversionResult(fromValue: mm, fromUnit: "mm", toValue: sun, toUnit: "寸")
    }

    /// 坪 → m² 変換
    func tsuboToSquareMeters(_ tsubo: Double) -> UnitConversionResult {
        let sqm = tsubo * tsuboToSqm
        return UnitConversionResult(fromValue: tsubo, fromUnit: "坪", toValue: sqm, toUnit: "m²")
    }

    /// m² → 坪 変換
    func squareMetersToTsubo(_ sqm: Double) -> UnitConversionResult {
        let tsubo = sqm / tsuboToSqm
        return UnitConversionResult(fromValue: sqm, fromUnit: "m²", toValue: tsubo, toUnit: "坪")
    }

    // MARK: - Area Calculations

    /// 長方形の面積計算
    func calculateRectangleArea(width: Double, height: Double, unit: String = "m²") -> AreaResult {
        let area = width * height
        return AreaResult(
            shapeType: "長方形",
            dimensions: ["幅": width, "高さ": height],
            area: area,
            unit: unit
        )
    }

    /// 三角形の面積計算
    func calculateTriangleArea(base: Double, height: Double, unit: String = "m²") -> AreaResult {
        let area = base * height / 2
        return AreaResult(
            shapeType: "三角形",
            dimensions: ["底辺": base, "高さ": height],
            area: area,
            unit: unit
        )
    }

    /// 円の面積計算
    func calculateCircleArea(radius: Double, unit: String = "m²") -> AreaResult {
        let area = Double.pi * radius * radius
        return AreaResult(
            shapeType: "円",
            dimensions: ["半径": radius],
            area: area,
            unit: unit
        )
    }

    /// 台形の面積計算
    func calculateTrapezoidArea(topWidth: Double, bottomWidth: Double, height: Double, unit: String = "m²") -> AreaResult {
        let area = (topWidth + bottomWidth) * height / 2
        return AreaResult(
            shapeType: "台形",
            dimensions: ["上辺": topWidth, "下辺": bottomWidth, "高さ": height],
            area: area,
            unit: unit
        )
    }

    // MARK: - Volume Calculations

    /// 直方体の体積計算
    func calculateRectangularVolume(width: Double, height: Double, depth: Double, unit: String = "m³") -> VolumeResult {
        let volume = width * height * depth
        return VolumeResult(
            shapeType: "直方体",
            dimensions: ["幅": width, "高さ": height, "奥行": depth],
            volume: volume,
            unit: unit
        )
    }

    /// 円柱の体積計算
    func calculateCylinderVolume(radius: Double, height: Double, unit: String = "m³") -> VolumeResult {
        let volume = Double.pi * radius * radius * height
        return VolumeResult(
            shapeType: "円柱",
            dimensions: ["半径": radius, "高さ": height],
            volume: volume,
            unit: unit
        )
    }

    /// 円錐の体積計算
    func calculateConeVolume(radius: Double, height: Double, unit: String = "m³") -> VolumeResult {
        let volume = Double.pi * radius * radius * height / 3
        return VolumeResult(
            shapeType: "円錐",
            dimensions: ["半径": radius, "高さ": height],
            volume: volume,
            unit: unit
        )
    }

    /// 球の体積計算
    func calculateSphereVolume(radius: Double, unit: String = "m³") -> VolumeResult {
        let volume = 4.0 / 3.0 * Double.pi * radius * radius * radius
        return VolumeResult(
            shapeType: "球",
            dimensions: ["半径": radius],
            volume: volume,
            unit: unit
        )
    }

    // MARK: - Weight Calculations

    /// 重量計算（体積と密度から）
    func calculateWeight(volume: Double, volumeUnit: String, material: MaterialDensity) -> WeightResult {
        // 体積をm³に変換
        let volumeInCubicMeters: Double
        switch volumeUnit {
        case "cm³":
            volumeInCubicMeters = volume / 1_000_000
        case "L":
            volumeInCubicMeters = volume / 1_000
        case "mm³":
            volumeInCubicMeters = volume / 1_000_000_000
        default: // m³
            volumeInCubicMeters = volume
        }

        let weightInKg = volumeInCubicMeters * material.density

        // 適切な単位を選択
        let (weight, weightUnit): (Double, String)
        if weightInKg >= 1000 {
            weight = weightInKg / 1000
            weightUnit = "t"
        } else if weightInKg < 1 {
            weight = weightInKg * 1000
            weightUnit = "g"
        } else {
            weight = weightInKg
            weightUnit = "kg"
        }

        return WeightResult(
            materialType: material.rawValue,
            volume: volume,
            volumeUnit: volumeUnit,
            density: material.density,
            weight: weight,
            weightUnit: weightUnit
        )
    }

    // MARK: - Input Validation

    func validatePositiveNumber(_ value: Double?, fieldName: String) -> ValidationResult {
        guard let value = value else {
            return .invalid("\(fieldName)を入力してください")
        }
        guard value > 0 else {
            return .invalid("\(fieldName)は0より大きい値を入力してください")
        }
        return .valid
    }

    func validateNonNegativeNumber(_ value: Double?, fieldName: String) -> ValidationResult {
        guard let value = value else {
            return .invalid("\(fieldName)を入力してください")
        }
        guard value >= 0 else {
            return .invalid("\(fieldName)は0以上の値を入力してください")
        }
        return .valid
    }

    func validateAngle(_ value: Double?, fieldName: String) -> ValidationResult {
        guard let value = value else {
            return .invalid("\(fieldName)を入力してください")
        }
        guard value > 0 && value < 90 else {
            return .invalid("\(fieldName)は0°〜90°の範囲で入力してください")
        }
        return .valid
    }

    func validatePositiveInteger(_ value: Int?, fieldName: String) -> ValidationResult {
        guard let value = value else {
            return .invalid("\(fieldName)を入力してください")
        }
        guard value > 0 else {
            return .invalid("\(fieldName)は1以上の整数を入力してください")
        }
        return .valid
    }
}

// MARK: - JSON Encoding Helpers

extension CalculationEngine {
    func encodeToJSON<T: Encodable>(_ value: T) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        if let data = try? encoder.encode(value),
           let string = String(data: data, encoding: .utf8) {
            return string
        }
        return "{}"
    }

    func decodeFromJSON<T: Decodable>(_ json: String, as type: T.Type) -> T? {
        guard let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
