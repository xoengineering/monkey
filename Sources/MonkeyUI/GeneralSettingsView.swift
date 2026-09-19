import SwiftUI

struct GeneralSettingsView: View {
  @Binding var defaultInstructions: String
  @AppStorage(GeneralSettings.startingLinesKey)
  private var startingLines = GeneralSettings.defaultStartingLines

  var body: some View {
    Form {
      Section {
        // Fixed height so that the editor scrolls long text internally
        // instead of growing the window height
        TextEditor(text: $defaultInstructions)
          .font(.body)
          .frame(height: 100)
      } header: {
        Text("Default Instructions")
      } footer: {
        Text("Used for new conversations. Each conversation can override this.")
      }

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
