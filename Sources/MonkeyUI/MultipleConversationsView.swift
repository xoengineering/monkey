import SwiftUI

/// The detail pane while several conversations are selected in the sidebar.
struct MultipleConversationsView: View {
  let count: Int

  var body: some View {
    ContentUnavailableView {
      Label("\(count) Conversations Selected", systemImage: "doc.on.doc")
    } description: {
      Text("Press ⌘⌫ to delete them.")
    }
  }
}
