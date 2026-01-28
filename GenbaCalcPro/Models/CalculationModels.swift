import Foundation

// MARK: - Calculation Types

enum CalculationType: String, CaseIterable, Identifiable {
    case roofSlope = "roof_slope"
    case stairSlope = "stair_slope"
    case pitch = "pitch"
    case paintMix = "paint_mix"
    case concreteMix = "concrete_mix"
    case mortarMix = "mortar_mix"
    case unitShakuToMetric = "unit_shaku_metric"
    case unitTsuboToSqm = "unit_tsubo_sqm"
    case unitSunToMm = "unit_sun_mm"
    // 新規追加
    case area = "area"
    case volume = "volume"
    case weight = "weight"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .roofSlope: return "屋根勾配"
        case .stairSlope: return "階段勾配"
        case .pitch: return "ピッチ間隔"
        case .paintMix: return "塗料配合"
        case .concreteMix: return "コンクリート配合"
        case .mortarMix: return "モルタル配合"
        case .unitShakuToMetric: return "尺⇔cm"
        case .unitTsuboToSqm: return "坪⇔m²"
        case .unitSunToMm: return "寸⇔mm"
        case .area: return "面積計算"
        case .volume: return "体積計算"
        case .weight: return "重量計算"
        }
    }

    var iconName: String {
        switch self {
        case .roofSlope: return "house.fill"
        case .stairSlope: return "stairs"
        case .pitch: return "ruler.fill"
        case .paintMix: return "drop.fill"
        case .concreteMix: return "cube.fill"
        case .mortarMix: return "square.stack.3d.up.fill"
        case .unitShakuToMetric, .unitTsuboToSqm, .unitSunToMm: return "arrow.left.arrow.right"
        case .area: return "square.fill"
        case .volume: return "cube.transparent"
        case .weight: return "scalemass.fill"
        }
    }

    var category: CalculationCategory {
        switch self {
        case .roofSlope, .stairSlope:
            return .slope
        case .pitch:
            return .pitch
        case .paintMix, .concreteMix, .mortarMix:
            return .material
        case .unitShakuToMetric, .unitTsuboToSqm, .unitSunToMm:
            return .unit
        case .area, .volume, .weight:
            return .measurement
        }
    }
}

enum CalculationCategory: String, CaseIterable, Identifiable {
    case slope = "勾配・角度"
    case pitch = "ピッチ間隔"
    case material = "材料配合"
    case unit = "単位変換"
    case measurement = "面積・体積・重量"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .slope: return "angle"
        case .pitch: return "ruler.fill"
        case .material: return "drop.fill"
        case .unit: return "arrow.left.arrow.right"
        case .measurement: return "square.stack.3d.up"
        }
    }

    var types: [CalculationType] {
        CalculationType.allCases.filter { $0.category == self }
    }
}

// MARK: - Slope Calculation Results

struct SlopeResult: Codable, Equatable {
    let angleDegrees: Double
    let slopeRatio: String
    let rise: Double
    let run: Double
    let hypotenuse: Double
    let percentGrade: Double

    var formattedAngle: String {
        String(format: "%.2f°", angleDegrees)
    }

    var formattedPercent: String {
        String(format: "%.1f%%", percentGrade)
    }

    var formattedHypotenuse: String {
        String(format: "%.2f", hypotenuse)
    }
}

// MARK: - Pitch Calculation Results

struct PitchResult: Codable, Equatable {
    let totalLength: Double
    let divisions: Int
    let positions: [Double]
    let spacing: Double

    var formattedSpacing: String {
        String(format: "%.2f", spacing)
    }

    var formattedPositions: [String] {
        positions.map { String(format: "%.2f", $0) }
    }
}

// MARK: - Material Mix Results

struct MaterialMixResult: Codable, Equatable {
    let materials: [MaterialAmount]
    let totalAmount: Double
    let mixType: String

    struct MaterialAmount: Codable, Equatable, Identifiable {
        let id: UUID
        let name: String
        let amount: Double
        let unit: String

        init(name: String, amount: Double, unit: String) {
            self.id = UUID()
            self.name = name
            self.amount = amount
            self.unit = unit
        }

        var formattedAmount: String {
            String(format: "%.2f %@", amount, unit)
        }
    }
}

// MARK: - Unit Conversion Results

struct UnitConversionResult: Codable, Equatable {
    let fromValue: Double
    let fromUnit: String
    let toValue: Double
    let toUnit: String

    var formattedFrom: String {
        String(format: "%.4f %@", fromValue, fromUnit)
    }

    var formattedTo: String {
        String(format: "%.4f %@", toValue, toUnit)
    }
}

// MARK: - Paint Mix Ratios

enum PaintMixRatio: String, CaseIterable, Identifiable {
    case ratio_1_1 = "1:1"
    case ratio_2_1 = "2:1"
    case ratio_3_1 = "3:1"
    case ratio_4_1 = "4:1"
    case ratio_5_1 = "5:1"
    case ratio_10_1 = "10:1"

    var id: String { rawValue }

    var mainRatio: Double {
        switch self {
        case .ratio_1_1: return 1
        case .ratio_2_1: return 2
        case .ratio_3_1: return 3
        case .ratio_4_1: return 4
        case .ratio_5_1: return 5
        case .ratio_10_1: return 10
        }
    }

    var hardenerRatio: Double { 1 }

    var displayName: String {
        "主剤:\(Int(mainRatio)) / 硬化剤:\(Int(hardenerRatio))"
    }
}

// MARK: - Concrete Mix Ratios

enum ConcreteMixRatio: String, CaseIterable, Identifiable {
    case standard = "1:2:4"
    case rich = "1:1.5:3"
    case lean = "1:3:6"

    var id: String { rawValue }

    var cement: Double {
        switch self {
        case .standard: return 1
        case .rich: return 1
        case .lean: return 1
        }
    }

    var sand: Double {
        switch self {
        case .standard: return 2
        case .rich: return 1.5
        case .lean: return 3
        }
    }

    var gravel: Double {
        switch self {
        case .standard: return 4
        case .rich: return 3
        case .lean: return 6
        }
    }

    var displayName: String {
        switch self {
        case .standard: return "標準 (1:2:4)"
        case .rich: return "富配合 (1:1.5:3)"
        case .lean: return "貧配合 (1:3:6)"
        }
    }
}

// MARK: - Mortar Mix Ratios

enum MortarMixRatio: String, CaseIterable, Identifiable {
    case standard = "1:3"
    case rich = "1:2"
    case lean = "1:4"

    var id: String { rawValue }

    var cement: Double { 1 }

    var sand: Double {
        switch self {
        case .standard: return 3
        case .rich: return 2
        case .lean: return 4
        }
    }

    var displayName: String {
        switch self {
        case .standard: return "標準 (1:3)"
        case .rich: return "富配合 (1:2)"
        case .lean: return "貧配合 (1:4)"
        }
    }
}

// MARK: - Area Calculation Results

struct AreaResult: Codable, Equatable {
    let shapeType: String
    let dimensions: [String: Double]
    let area: Double
    let unit: String

    var formattedArea: String {
        String(format: "%.2f %@", area, unit)
    }
}

// MARK: - Volume Calculation Results

struct VolumeResult: Codable, Equatable {
    let shapeType: String
    let dimensions: [String: Double]
    let volume: Double
    let unit: String

    var formattedVolume: String {
        String(format: "%.2f %@", volume, unit)
    }
}

// MARK: - Weight Calculation Results

struct WeightResult: Codable, Equatable {
    let materialType: String
    let volume: Double
    let volumeUnit: String
    let density: Double
    let weight: Double
    let weightUnit: String

    var formattedWeight: String {
        String(format: "%.2f %@", weight, weightUnit)
    }

    var formattedVolume: String {
        String(format: "%.2f %@", volume, volumeUnit)
    }
}

// MARK: - Shape Types

enum AreaShapeType: String, CaseIterable, Identifiable {
    case rectangle = "長方形"
    case triangle = "三角形"
    case circle = "円"
    case trapezoid = "台形"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .rectangle: return "rectangle.fill"
        case .triangle: return "triangle.fill"
        case .circle: return "circle.fill"
        case .trapezoid: return "trapezoid.and.line.vertical.fill"
        }
    }
}

enum VolumeShapeType: String, CaseIterable, Identifiable {
    case rectangular = "直方体"
    case cylinder = "円柱"
    case cone = "円錐"
    case sphere = "球"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .rectangular: return "cube.fill"
        case .cylinder: return "cylinder.fill"
        case .cone: return "cone.fill"
        case .sphere: return "globe"
        }
    }
}

// MARK: - Material Density (kg/m³)

enum MaterialDensity: String, CaseIterable, Identifiable {
    case steel = "鉄・鋼"
    case aluminum = "アルミニウム"
    case copper = "銅"
    case stainless = "ステンレス"
    case concrete = "コンクリート"
    case wood = "木材（杉）"
    case glass = "ガラス"
    case water = "水"

    var id: String { rawValue }

    var density: Double {
        switch self {
        case .steel: return 7850
        case .aluminum: return 2700
        case .copper: return 8960
        case .stainless: return 7930
        case .concrete: return 2400
        case .wood: return 380
        case .glass: return 2500
        case .water: return 1000
        }
    }

    var displayName: String {
        "\(rawValue) (\(Int(density)) kg/m³)"
    }
}

// MARK: - Input Validation

struct ValidationResult {
    let isValid: Bool
    let errorMessage: String?

    static let valid = ValidationResult(isValid: true, errorMessage: nil)

    static func invalid(_ message: String) -> ValidationResult {
        ValidationResult(isValid: false, errorMessage: message)
    }
}

// MARK: - History Display Model

struct HistoryDisplayItem: Identifiable {
    let id: UUID
    let calculationType: CalculationType
    let title: String
    let inputSummary: String
    let resultSummary: String
    let memo: String?
    let createdAt: Date

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy/MM/dd HH:mm"
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter.string(from: createdAt)
    }

    var shortDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM/dd"
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter.string(from: createdAt)
    }
}
