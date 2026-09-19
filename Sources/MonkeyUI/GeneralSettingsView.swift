import SwiftUI

struct GeneralSettingsView: View {
  @Binding var defaultInstructions: String
  @AppStorage(GeneralSettings.startingLinesKey)
  private var startingLines = GeneralSettings.defaultStartingLines

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      // Outside the Form so the editor *is* the section's rounded box, rather
      // than a row inset inside it.
      VStack(alignment: .leading, spacing: 8) {
        Text("Default Instructions")
          .font(.headline)
          .padding(.leading, 10)
        // Fixed height so that the editor scrolls long text internally
        // instead of growing the window height
        TextEditor(text: $defaultInstructions)
          .font(.body)
          // Padding goes inside the box: drop the editor's own background and
          // paint one around the padded editor instead.
          .scrollContentBackground(.hidden)
          .padding(.vertical, 8)
          .padding(.horizontal, 4)
          .frame(height: 100)
          .background(.background)
          .clipShape(.rect(cornerRadius: 10))
          .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.separator))
        Text("Used for new conversations. Each conversation can override this.")
          .font(.caption)
          .foregroundStyle(.secondary)
          .padding(.leading, 10)
      }
      .padding(.horizontal, 20)
      .padding(.top, 20)

      Form {
        Section {
          Slider(value: startingLinesSlider, in: startingLinesSliderRange, step: 1)
            .labelsHidden()
            .frame(maxWidth: .infinity)
        } header: {
          Text("Compose Field Height")
        } footer: {
          Text("Measured in lines of text.")
        }
      }
      .formStyle(.grouped)
      .scrollDisabled(true)
    }
    // Report the content's height as the ideal,
    // so the Settings window fits each tab and resizes when switching.
    .fixedSize(horizontal: false, vertical: true)
    .frame(minWidth: 420, maxWidth: 420, alignment: .top)
  }

  /// `Slider` binds a floating-point value; the setting is whole lines.
  private var startingLinesSlider: Binding<Double> {
    Binding(
      get: { Double(startingLines) },
      set: { startingLines = Int($0.rounded()) }
    )
  }

  private var startingLinesSliderRange: ClosedRange<Double> {
    let range = GeneralSettings.startingLinesRange
    return Double(range.lowerBound)...Double(range.upperBound)
  }
}
