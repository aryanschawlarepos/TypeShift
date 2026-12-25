import SwiftUI

struct StyleEditorView: View {
    @Binding var style: TextStyle

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            FontPickerView(fontFamily: $style.fontFamily)
            Text("The quick brown fox jumps over the lazy dog.")
                .font(.custom(style.fontFamily, size: 17 * style.sizePercent / 100))
                .lineSpacing(max(0, (style.lineHeight - 1) * 17 * style.sizePercent / 100))
            Stepper("Weight \(style.fontWeight)", value: $style.fontWeight, in: 100...900, step: 100)
            slider("Size", value: $style.sizePercent, range: 50...200, suffix: "%")
            slider("Line height", value: $style.lineHeight, range: 0.8...3, suffix: "")
            slider("Letter spacing", value: $style.letterSpacing, range: -2...12, suffix: "px")
            slider("Word spacing", value: $style.wordSpacing, range: -4...24, suffix: "px")
            slider("Paragraph spacing", value: $style.paragraphSpacing, range: 0...48, suffix: "px")
            Picker("Alignment", selection: $style.alignment) {
                ForEach(TextAlignmentOption.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
        }
        .onChange(of: style) { _, newValue in
            style = newValue.sanitized()
        }
    }

    private func slider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, suffix: String) -> some View {
        VStack(alignment: .leading) {
            Text("\(title) \(formatted(value.wrappedValue))\(suffix)")
            Slider(value: value, in: range)
        }
        .accessibilityElement(children: .combine)
    }

    private func formatted(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.2f", value)
    }
}
