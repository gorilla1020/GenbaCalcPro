import SwiftUI

struct CalculationListView: View {
    @State private var selectedCategory: CalculationCategory?
    @State private var selectedType: CalculationType?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    ForEach(CalculationCategory.allCases) { category in
                        CategorySection(
                            category: category,
                            selectedType: $selectedType
                        )
                    }
                }
                .padding()
            }
            .background(Color.appBackground)
            .navigationTitle("現場計算Pro")
            .navigationDestination(item: $selectedType) { type in
                destinationView(for: type)
            }
        }
    }

    @ViewBuilder
    private func destinationView(for type: CalculationType) -> some View {
        switch type {
        case .roofSlope:
            SlopeCalculatorView()
        case .stairSlope:
            StairCalculatorView()
        case .pitch:
            PitchCalculatorView()
        case .paintMix:
            MaterialMixView(mixType: .paint)
        case .concreteMix:
            MaterialMixView(mixType: .concrete)
        case .mortarMix:
            MaterialMixView(mixType: .mortar)
        case .unitShakuToMetric:
            UnitConverterView(conversionType: .shakuCm)
        case .unitTsuboToSqm:
            UnitConverterView(conversionType: .tsuboSqm)
        case .unitSunToMm:
            UnitConverterView(conversionType: .sunMm)
        case .area:
            AreaCalculatorView()
        case .volume:
            VolumeCalculatorView()
        case .weight:
            WeightCalculatorView()
        }
    }
}

struct CategorySection: View {
    let category: CalculationCategory
    @Binding var selectedType: CalculationType?

    private var columns: [GridItem] {
        [GridItem(.flexible()), GridItem(.flexible())]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: category.iconName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(categoryColor)

                Text(category.rawValue)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.appText)
            }
            .padding(.horizontal, 4)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(category.types) { type in
                    CalculationTypeButton(type: type) {
                        selectedType = type
                    }
                }
            }
        }
    }

    private var categoryColor: Color {
        switch category {
        case .slope: return .slopeColor
        case .pitch: return .pitchColor
        case .material: return .materialColor
        case .unit: return .unitColor
        case .measurement: return .cyan
        }
    }
}

#Preview {
    CalculationListView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
