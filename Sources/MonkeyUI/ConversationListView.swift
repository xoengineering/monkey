import MonkeyCore
import SwiftUI

struct ConversationListView: View {
  var viewModel: ConversationListViewModel
  @Binding var selection: Set<ConversationID>
  /// Owned by the parent so ⇧⌘[ / ⇧⌘] step through the same filtered list.
  @Binding var searchText: String
  /// Kept visible at the top while the search hides it (`SidebarContents`).
  var pinnedID: ConversationID?
  /// Owned by the parent, which switches off its commands while the delete
  /// confirmation is up.
  @Binding var pendingDeletion: DeletionConfirmation?
  /// Bumped by the parent when it wants keyboard focus moved into the list
  /// (e.g. after a ⌘1–⌘9 jump), so the selection shows blue, not gray.
  var focusRequest = 0
  /// Bumped by the parent to focus the search field (⌘F).
  var searchRequest = 0
  var focusedPane: FocusState<FocusedPane?>.Binding
  @State private var renamingID: ConversationID?
  @State private var renameText = ""
  @State private var hoveredID: ConversationID?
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
          List(selection: $selection) {
            if let pinned = contents.pinned {
              Section("Current") {
                // ForEach, not a bare row: it supplies the id the List needs to
                // draw this row's selection and to scroll to it.
                ForEach([pinned]) { row(for: $0) }
              }
              Section("Matches") {
                ForEach(contents.matches) { row(for: $0) }
              }
            } else {
              ForEach(contents.matches) { row(for: $0) }
            }
          }
          // ↑/↓ scroll the list themselves; ⌘1–9 and ⇧⌘[ / ⇧⌘] select from
          // outside it, so bring the selected row into view (minimal scroll).
          // Only for a single selection; ⇧↑/↓ extend it and scroll on their own.
          .onChange(of: selection) {
            guard selection.count == 1, let selected = selection.first else { return }
            withAnimation { scrollProxy.scrollTo(selected) }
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
              selectFirstMatchUnlessOneIsSelected()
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
    .alert(
      pendingDeletion?.title ?? "", isPresented: deleteBinding, presenting: pendingDeletion
    ) { confirmation in
      Button("Delete", role: .destructive) { delete(confirmation.conversations) }
        // The same ⌘⌫ that asked confirms; Escape cancels.
        .keyboardShortcut(.delete, modifiers: .command)
      Button("Cancel", role: .cancel) {}
    } message: { confirmation in
      Text(confirmation.message)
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
          // Just this row, even when several are selected.
          Button("Delete", systemImage: "xmark.circle.fill") {
            pendingDeletion = DeletionConfirmation(conversations: [conversation])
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
    // so this keeps focus in the list (blue selection), where ↑/↓ move, Return
    // renames, and ⌘⌫ deletes. Simultaneous, so the List still does the
    // selecting itself, including ⌘-click and ⇧-click. Only a brand-new
    // conversation sends focus to the composer.
    .simultaneousGesture(
      TapGesture().onEnded {
        guard renamingID != conversation.id else { return }
        focusedPane.wrappedValue = .list
      }
    )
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
        pendingDeletion = DeletionConfirmation(conversations: contextTargets(for: conversation))
      }
    }
    #if os(iOS)
      .swipeActions(edge: .trailing) {
        Button("Delete", systemImage: "trash", role: .destructive) {
          pendingDeletion = DeletionConfirmation(conversations: [conversation])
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

  private var contents: SidebarContents {
    SidebarContents(conversations: viewModel.conversations, query: searchText, pinnedID: pinnedID)
  }

  /// In sidebar order.
  private var selectedConversations: [Conversation] {
    viewModel.conversations.filter { selection.contains($0.id) }
  }

  /// Like Finder: a context menu on a row that's part of a multiple selection
  /// acts on the whole selection; on any other row, just that row.
  private func contextTargets(for conversation: Conversation) -> [Conversation] {
    selection.contains(conversation.id) ? selectedConversations : [conversation]
  }

  /// Return in the search field picks a result; every other way into the list
  /// only moves focus and leaves the selection alone.
  private func selectFirstMatchUnlessOneIsSelected() {
    let matches = contents.matches
    guard !matches.contains(where: { selection.contains($0.id) }) else { return }
    guard let first = matches.first else { return }
    selection = [first.id]
  }

  private var selectedConversationActions: SelectedConversationActions? {
    // Nothing while the delete confirmation is up: ↩ would start a rename.
    let selected = selectedConversations
    guard pendingDeletion == nil, !selected.isEmpty else { return nil }
    var rename: (() -> Void)?
    if selected.count == 1, let only = selected.first {
      // The rename field lives inside the focused list, so a bare Return
      // reaches this command before the field's own key handler.
      rename = { renamingID == only.id ? commitRename(only) : beginRename(only) }
    }
    return SelectedConversationActions(
      count: selected.count,
      delete: { pendingDeletion = DeletionConfirmation(conversations: selected) },
      rename: rename)
  }

  private func delete(_ conversations: [Conversation]) {
    // Out of the selection first, so the detail doesn't count deleted rows.
    selection.subtract(conversations.map(\.id))
    Task {
      for conversation in conversations {
        await viewModel.delete(conversation)
      }
    }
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
