import SwiftUI

struct GeneralSettingsView: View {
  @Binding var defaultInstructions: String
  @AppStorage(GeneralSettings.startingLinesKey)
  private var startingLines = GeneralSettings.defaultStartingLines

  var body: some View {
    Form {
      Section("Default Instructions") {
        TextEditor(text: $defaultInstructions)
          .font(.body)
          .frame(minHeight: 100)
        Text("Used for new conversations. Each conversation can override this.")
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Section("Message Field") {
        Stepper(
          "Starting Height: ^[\(startingLines) line](inflect: true)",
          value: $startingLines, in: GeneralSettings.startingLinesRange)
        Text(
          """
          Drag the border above the message field to resize it. \
          It never grows past the window, less room for the message list.
          """
        )
        .font(.caption)
        .foregroundStyle(.secondary)
      }
    }
    .formStyle(.grouped)
    .scrollDisabled(true)
    // Report the content's height as the ideal, so the Settings window fits
    // each tab and resizes when switching.
    .fixedSize(horizontal: false, vertical: true)
    .frame(minWidth: 420, maxWidth: 420, alignment: .top)
  }
}
