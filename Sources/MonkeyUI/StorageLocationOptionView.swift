import SwiftUI

/// One selectable storage-location box: title, description, and a radio
/// indicator. The whole box is the button; selection shows as a checked
/// radio and a tinted row background.
struct StorageLocationOptionView: View {
  var title: String
  var description: String
  var isSelected: Bool
  var select: () -> Void

  var body: some View {
    Button(action: select) {
      HStack(alignment: .center, spacing: 12) {
        VStack(alignment: .leading, spacing: 4) {
          Text(title)
          Text(description)
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        Spacer(minLength: 0)
        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
          .imageScale(.large)
      }
      .padding(12)
      .frame(maxWidth: .infinity)
      .contentShape(Rectangle())
      // Selected: accent fill with white text. Unselected: a quiet neutral.
      .foregroundStyle(isSelected ? Color.white : Color.primary)
      .background(
        isSelected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.quaternary),
        in: .rect(cornerRadius: 10))
    }
    .buttonStyle(.plain)
  }
}
