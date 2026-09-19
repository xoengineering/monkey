import MonkeyCore
import SwiftUI

struct MessageThreadView: View {
  var viewModel: ConversationDetailViewModel
  @State private var scrollPosition = ScrollPosition(idType: MessageID.self)

  var body: some View {
    ScrollView {
      LazyVStack(spacing: 12) {
        if viewModel.canLoadOlderMessages {
          Color.clear
            .frame(height: 1)
            .onAppear { loadOlderPreservingScrollPosition() }
        }

        ForEach(viewModel.messages) { message in
          MessageRowView(message: message)
            .id(message.id)
        }
      }
      .padding()
      .scrollTargetLayout()
      // The lazy stack and its scroll view were two extra ⌃Tab stops between
      // the sidebar and the composer (found via AX focus probing).
      .focusable(false)
    }
    .focusable(false)
    .scrollPosition($scrollPosition)
    .defaultScrollAnchor(.bottom)
    // A new last message (the one just sent, then the reply) scrolls into
    // view. Keyed on the last ID, not the count, so paging in older messages
    // at the top doesn't yank the thread to the bottom.
    .onChange(of: viewModel.messages.last?.id) {
      withAnimation { scrollPosition.scrollTo(edge: .bottom) }
    }
    // The automatic style draws a 1px separator under the title bar once the
    // thread scrolls beneath it; soft fades instead of ruling a line.
    .scrollEdgeEffectStyle(.soft, for: .top)
  }

  private func loadOlderPreservingScrollPosition() {
    let anchorID = viewModel.messages.first?.id
    Task {
      await viewModel.loadOlderMessagesIfNeeded()
      if let anchorID {
        scrollPosition.scrollTo(id: anchorID)
      }
    }
  }
}
