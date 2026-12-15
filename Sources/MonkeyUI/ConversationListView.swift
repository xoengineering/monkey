import MonkeyCore
import SwiftUI

struct ConversationListView: View {
  var viewModel: ConversationListViewModel
  @Binding var selection: ConversationID?
  /// Bumped by the parent when it wants keyboard focus moved into the list
  /// (e.g. after a ⌘1–⌘9 jump), so the selection shows blue, not gray.
  var focusRequest = 0
  /// Bumped by the parent to focus the search field (⌘F).
  var searchRequest = 0
  var focusedPane: FocusState<FocusedPane?>.Binding
  @State private var renamingID: ConversationID?
  @State private var renameText = ""
  @State private var pendingDeletion: Conversation?
  @State private var hoveredID: ConversationID?
  @State private var searchText = ""
  @Environment(\.textScale) private var textScale
  @FocusState private var renameFieldFocused: Bool

  var body: some View {
    Group {
      if viewModel.conversations.isEmpty {
        ContentUnavailableView(
          "No Conversations", systemImage: "bubble.left.and.bubble.right",
          description: Text("Create a new conversation to get started."))
      } else {
        ScrollViewReader { scrollProxy in
          List(filteredConversations, selection: $selection) { conversation in
            row(for: conversation)
          }
          // ↑/↓ scroll the list themselves; ⌘1–9 and ⇧⌘[ / ⇧⌘] select from
          // outside it, so bring the selected row into view (minimal scroll).
          .onChange(of: selection) {
            guard let selection else { return }
            withAnimation { scrollProxy.scrollTo(selection) }
          }
          // Breathing room so a selected first row isn't flush against the
          // search field. (`contentMargins` is ignored by List on macOS.)
          .safeAreaInset(edge: .top, spacing: 0) {
            Color.clear.frame(height: 10)
          }
          .focused(focusedPane, equals: .list)
          .safeAreaInset(edge: .top, spacing: 0) {
            SidebarSearchField(text: $searchText, focusedPane: focusedPane) {
              focusedPane.wrappedValue = .list
              selectFirstFilteredIfSelectionHidden()
            }
            .padding(.horizontal, 10)
            .padding(.top, 10)
          }
          // Return and ⌘⌫ arrive as File-menu key equivalents, not key presses
          // on the list, because `.onKeyPress`/`.onDeleteCommand` on a `List`
          // never fired here even with the list focused.
          .focusedValue(\.selectedConversationActions, selectedConversationActions)
        }
      }
    }
    .task { await viewModel.refresh() }
    .onChange(of: focusRequest) { focusedPane.wrappedValue = .list }
    .onChange(of: searchRequest) { focusedPane.wrappedValue = .search }
    // Arriving in the list (Tab or Return out of the search field) lands on
    // the first match, so ↑/↓ take over from there.
    .onChange(of: focusedPane.wrappedValue) { selectFirstFilteredIfSelectionHidden() }
    .alert(
      "Delete “\(pendingDeletion?.title ?? "")”?", isPresented: deleteBinding,
      presenting: pendingDeletion
    ) { conversation in
      Button("Delete", role: .destructive) {
        Task { await viewModel.delete(conversation) }
      }
      Button("Cancel", role: .cancel) {}
    } message: { _ in
      Text("Its messages are deleted from disk. This can’t be undone.")
    }
    .alert(
      "Something Went Wrong",
      isPresented: Binding(
        get: { viewModel.errorMessage != nil },
        set: { if !$0 { viewModel.errorMessage = nil } })
    ) {
      Button("OK") {}
    } message: {
      Text(viewModel.errorMessage ?? "")
    }
  }

  @ViewBuilder
  private func row(for conversation: Conversation) -> some View {
    HStack {
      VStack(alignment: .leading) {
        titleView(for: conversation)
          // Same height whether it's the Text or the rename TextField, so
          // entering rename mode doesn't grow the row and shift its neighbors.
          .frame(height: titleHeight, alignment: .leading)
        Text("\(conversation.messageCount) messages")
          .font(.caption(scaledBy: textScale))
          .foregroundStyle(.secondary)
      }
      .padding(.vertical, 2)
      Spacer(minLength: 0)
      #if os(macOS)
        if hoveredID == conversation.id, renamingID != conversation.id {
          Button("Delete", systemImage: "xmark.circle.fill") {
            pendingDeletion = conversation
          }
          .buttonStyle(.plain)
          .labelStyle(.iconOnly)
          .foregroundStyle(.secondary)
        }
      #endif
    }
    .contentShape(Rectangle())
    // Finder-style type-select: with the list focused, typing the start of a
    // title jumps to it.
    .typeSelectEquivalent(conversation.title)
    // Clicking a row doesn't move keyboard focus off the composer on its own,
    // so selection is handled here: select the row and keep focus in the
    // list (blue selection), so ↑/↓ move, Return renames, and ⌘⌫ deletes.
    // Only a brand-new conversation sends focus to the composer.
    .onTapGesture {
      guard renamingID != conversation.id else { return }
      selection = conversation.id
      focusedPane.wrappedValue = .list
    }
    .onHover { isHovering in
      if isHovering {
        hoveredID = conversation.id
      } else if hoveredID == conversation.id {
        hoveredID = nil
      }
    }
    .contextMenu {
      Button("Rename", systemImage: "pencil") { beginRename(conversation) }
      Button("Delete", systemImage: "trash", role: .destructive) {
        pendingDeletion = conversation
      }
    }
    #if os(iOS)
      .swipeActions(edge: .trailing) {
        Button("Delete", systemImage: "trash", role: .destructive) {
          pendingDeletion = conversation
        }
      }
    #endif
  }

  @ViewBuilder
  private func titleView(for conversation: Conversation) -> some View {
    if renamingID == conversation.id {
      TextField("Title", text: $renameText)
        .textFieldStyle(.plain)
        .font(.body(scaledBy: textScale))
        .focused($renameFieldFocused)
        // Focus has to be requested once the field exists; setting the
        // FocusState before it's in the hierarchy is silently dropped.
        .onAppear { renameFieldFocused = true }
        .onKeyPress(.return) {
          commitRename(conversation)
          return .handled
        }
        .onKeyPress(.escape) {
          cancelRename()
          return .handled
        }
    } else {
      // Explicit: the root font doesn't reach into List rows on macOS.
      Text(conversation.title)
        .font(.body(scaledBy: textScale))
    }
  }

  /// Tall enough for a plain-style body TextField (measured 3pt taller than
  /// the Text it replaces).
  private var titleHeight: CGFloat { 22 * textScale }

  /// Title search (v1; message bodies are `monkey search`'s job, PLAN.md §6).
  private var filteredConversations: [Conversation] {
    let query = searchText.trimmingCharacters(in: .whitespaces)
    guard !query.isEmpty else { return viewModel.conversations }
    return viewModel.conversations.filter { $0.title.localizedCaseInsensitiveContains(query) }
  }

  private var selectedConversation: Conversation? {
    viewModel.conversations.first { $0.id == selection }
  }

  private func selectFirstFilteredIfSelectionHidden() {
    guard focusedPane.wrappedValue == .list else { return }
    let filtered = filteredConversations
    guard !filtered.contains(where: { $0.id == selection }) else { return }
    selection = filtered.first?.id
  }

  private var selectedConversationActions: SelectedConversationActions? {
    guard let selected = selectedConversation else { return nil }
    return SelectedConversationActions(
      delete: { pendingDeletion = selected },
      // The rename field lives inside the focused list, so a bare Return
      // reaches this command before the field's own key handler.
      rename: { renamingID == selected.id ? commitRename(selected) : beginRename(selected) }
    )
  }

  private var deleteBinding: Binding<Bool> {
    Binding(
      get: { pendingDeletion != nil },
      set: { if !$0 { pendingDeletion = nil } }
    )
  }

  private func beginRename(_ conversation: Conversation) {
    renameText = conversation.title
    renamingID = conversation.id
    renameFieldFocused = true
  }

  private func commitRename(_ conversation: Conversation) {
    let title = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
    renamingID = nil
    focusedPane.wrappedValue = .list
    guard !title.isEmpty, title != conversation.title else { return }
    Task { await viewModel.rename(conversation, to: title) }
  }

  private func cancelRename() {
    renamingID = nil
    focusedPane.wrappedValue = .list
  }
}
