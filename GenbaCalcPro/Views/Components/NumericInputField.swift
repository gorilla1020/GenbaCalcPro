import SwiftUI

struct NumericInputField: View {
    let label: String
    let placeholder: String
    let unit: String
    @Binding var value: String
    var errorMessage: String?
    var keyboardType: UIKeyboardType = .decimalPad

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            HStack(spacing: 12) {
                TextField(placeholder, text: $value)
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .keyboardType(keyboardType)
                    .focused($isFocused)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel(label)
                    .accessibilityValue(value.isEmpty ? "未入力" : value)

                Text(unit)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.appSecondaryText)
                    .frame(minWidth: 40, alignment: .leading)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.appSecondaryBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(borderColor, lineWidth: isFocused ? 2 : 1)
                    )
            )

            if let error = errorMessage, !error.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12))
                    Text(error)
                        .font(.system(size: 13))
                }
                .foregroundColor(.red)
                .accessibilityLabel("エラー: \(error)")
            }
        }
    }

    private var borderColor: Color {
        if errorMessage != nil && !errorMessage!.isEmpty {
            return .red
        }
        return isFocused ? .appPrimary : .clear
    }
}

struct IntegerInputField: View {
    let label: String
    let placeholder: String
    let unit: String
    @Binding var value: String
    var errorMessage: String?

    var body: some View {
        NumericInputField(
            label: label,
            placeholder: placeholder,
            unit: unit,
            value: $value.integerOnly(),
            errorMessage: errorMessage,
            keyboardType: .numberPad
        )
    }
}

struct SegmentedInputField<T: Hashable & Identifiable>: View where T: RawRepresentable, T.RawValue == String {
    let label: String
    let options: [T]
    @Binding var selection: T
    let displayName: (T) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.appSecondaryText)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options) { option in
                        Button(action: {
                            HapticFeedback.selection()
                            selection = option
                        }) {
                            Text(displayName(option))
                                .font(.system(size: 14, weight: selection == option ? .semibold : .regular))
                                .foregroundColor(selection == option ? .white : .appText)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(selection == option ? Color.appPrimary : Color.appSecondaryBackground)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(displayName(option))
                        .accessibilityAddTraits(selection == option ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 4)
            }
        }
    }
}

#Preview("Numeric Input") {
    VStack(spacing: 20) {
        NumericInputField(
            label: "高さ（蹴上）",
            placeholder: "0",
            unit: "mm",
            value: .constant("180")
        )

        NumericInputField(
            label: "幅（踏面）",
            placeholder: "0",
            unit: "mm",
            value: .constant(""),
            errorMessage: "値を入力してください"
        )

        IntegerInputField(
            label: "分割数",
            placeholder: "0",
            unit: "個",
            value: .constant("5")
        )
    }
    .padding()
}
