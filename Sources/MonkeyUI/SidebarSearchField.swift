import SwiftUI

/// The sidebar's title search field. Our own instead of `.searchable`, whose
/// AppKit-drawn magnifying glass stays the same size at every text size.
struct SidebarSearchField: View {
  @Binding var text: String
  var focusedPane: FocusState<FocusedPane?>.Binding
  var onSubmit: () -> Void
  @Environment(\.textScale) private var textScale

  var body: some View {
    HStack(spacing: 4 * textScale) {
      // An SF Symbol sized by the font, so it scales with the text.
      Image(systemName: "magnifyingglass")
        .foregroundStyle(.secondary)
      TextField("Search", text: $text)
        .textFieldStyle(.plain)
        .focused(focusedPane, equals: .search)
        .onSubmit(onSubmit)
        // Tab goes down into the list. Left to the system's key-view loop it
        // goes to the message field instead. ⇧Tab and others pass through.
        .onKeyPress(.tab, phases: .down) { press in
          guard press.modifiers.isEmpty else { return .ignored }
          focusedPane.wrappedValue = .list
          return .handled
        }
        // Escape clears, like the system search field.
        .onKeyPress(.escape) {
          guard !text.isEmpty else { return .ignored }
          text = ""
          return .handled
        }
      if !text.isEmpty {
        Button("Clear Search", systemImage: "xmark.circle.fill") { text = "" }
          .buttonStyle(.plain)
          .labelStyle(.iconOnly)
          .foregroundStyle(.secondary)
      }
    }
    .font(.body(scaledBy: textScale))
    // Extra side padding keeps the icons clear of the capsule's round ends.
    .padding(.horizontal, 8 * textScale)
    .padding(.vertical, 4 * textScale)
    .background(.quaternary, in: Capsule())
  }
}
