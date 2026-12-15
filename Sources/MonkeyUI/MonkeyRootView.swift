import MonkeyCore
import SwiftUI
import Textual

public struct MonkeyRootView: View {
  public static let windowID = "main"

  var environment: AppEnvironment
  @Binding var defaultInstructions: String
  /// The sidebar's selection; several with ⌘-click, ⇧-click, ⇧↑/↓.
  @State private var selection: Set<ConversationID> = []
  /// The conversation just created here, whose composer should take focus
  /// when its detail view appears. Cleared once the selection moves on, so
  /// clicking back to it later behaves like any other sidebar click.
  @State private var newlyCreatedID: ConversationID?
  /// Per window, so it survives switching conversations (the detail view is
  /// recreated per selection) but starts fresh from Settings on relaunch.
  @State private var composerHeight: CGFloat?
  @State private var sidebarFocusRequest = 0
  @State private var sidebarSearchRequest = 0
  /// The sidebar's title filter, per window.
  @State private var searchText = ""
  /// The conversation open when the search began, kept at the top of the
  /// sidebar if the search hides it (`SidebarContents`).
  @State private var pinnedID: ConversationID?
  /// Set while the sidebar's delete confirmation is up, when the window's
  /// commands are switched off so only the alert takes keys.
  @State private var pendingDeletion: DeletionConfirmation?
  @FocusState private var focusedPane: FocusedPane?
  #if os(iOS)
    @State private var showingSettings = false
  #endif

  public init(environment: AppEnvironment, defaultInstructions: Binding<String>) {
    self.environment = environment
    self._defaultInstructions = defaultInstructions
  }

  public var body: some View {
    NavigationSplitView {
      ConversationListView(
        viewModel: environment.listViewModel, selection: $selection, searchText: $searchText,
        pinnedID: pinnedID, pendingDeletion: $pendingDeletion,
        focusRequest: sidebarFocusRequest, searchRequest: sidebarSearchRequest,
        focusedPane: $focusedPane
      )
      .id(environment.generation)
      .navigationSplitViewColumnWidth(min: 180, ideal: 240, max: 360)
      // Tab treats sidebar (search + list) and detail as two units, so Tab
      // from a list row goes to the composer, not back up to the search field.
      .focusSection()
    } detail: {
      let openConversation = environment.listViewModel.conversations.first { $0.id == openID }
      Group {
        if selection.count > 1 {
          MultipleConversationsView(count: selection.count)
        } else if let conversation = openConversation {
          ConversationDetailView(
            conversation: conversation, store: environment.store, backend: environment.backend,
            isSendingDisabled: environment.isMigrating,
            focusesComposerOnAppear: conversation.id == newlyCreatedID,
            focusedPane: $focusedPane,
            composerHeight: $composerHeight,
            onConversationUpdated: { Task { await environment.listViewModel.refresh() } }
          )
          .id(conversation.id)
        } else {
          ContentUnavailableView(
            "No Conversation Selected", systemImage: "bubble.left.and.bubble.right")
        }
      }
      // Keeps the thread and composer from being squeezed by a wide sidebar.
      .navigationSplitViewColumnWidth(min: 400, ideal: 600)
      .focusSection()
    }
    // On the split view, not the sidebar column: items attached to the sidebar
    // fold into the "»" overflow whenever the sidebar is collapsed.
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button("New Conversation", systemImage: "square.and.pencil", action: createConversation)
      }
      #if os(iOS)
        ToolbarItem(placement: .automatic) {
          Button("Settings", systemImage: "gearshape") {
            showingSettings = true
          }
        }
      #endif
    }
    .textual.imageAttachmentLoader(NoFetchImageAttachmentLoader())
    .focusedSceneValue(\.conversationActions, conversationActions)
    #if os(macOS)
      // ⌘M would minimize the window and leave the delete confirmation behind.
      .windowMinimizeBehavior(pendingDeletion == nil ? .automatic : .disabled)
      // Second shortcuts for the Go menu's Conversation List (⌘0) and
      // Message Field (⌘L) items. Zero-size and transparent rather than
      // `.hidden()`, which would also switch off their shortcuts.
      .background {
        Group {
          Button("Conversation List", action: focusConversationList)
          .keyboardShortcut(.leftArrow, modifiers: [.command, .option])
          Button("Message Field", action: focusMessageField)
          .keyboardShortcut(.rightArrow, modifiers: [.command, .option])
          .disabled(openID == nil)
        }
        .disabled(pendingDeletion != nil)
        .frame(width: 0, height: 0)
        .opacity(0)
        .accessibilityHidden(true)
      }
    #endif
    // A new storage generation rebuilds the sidebar (`.id`), which used to
    // reset the filter when it lived there; keep doing that.
    .onChange(of: environment.generation) {
      selection = []
      searchText = ""
    }
    .onChange(of: searchText) { previous, current in
      let wasBlank = previous.trimmingCharacters(in: .whitespaces).isEmpty
      let isBlank = current.trimmingCharacters(in: .whitespaces).isEmpty
      if isBlank {
        pinnedID = nil
      } else if wasBlank {
        pinnedID = openID
      }
    }
    .onChange(of: selection) {
      if openID != newlyCreatedID { newlyCreatedID = nil }
    }
    #if os(iOS)
      .sheet(isPresented: $showingSettings) {
        SettingsTabsView(defaultInstructions: $defaultInstructions, environment: environment)
      }
    #endif
  }

  /// The conversation shown in the detail view: the selection when it's
  /// exactly one, nil when it's none or several.
  private var openID: ConversationID? {
    selection.count == 1 ? selection.first : nil
  }

  /// Nil while the delete confirmation is up, which disables every command
  /// that reads it (New Conversation, Search, the Go menu).
  private var conversationActions: ConversationActions? {
    guard pendingDeletion == nil else { return nil }
    var focusComposer: (() -> Void)?
    if openID != nil { focusComposer = { focusMessageField() } }
    return ConversationActions(
      newConversation: createConversation,
      conversationTitles: environment.listViewModel.conversations.map(\.title),
      selectConversation: selectConversation(at:),
      selectAdjacentConversation: selectConversation(offsetBy:),
      searchConversations: { sidebarSearchRequest += 1 },
      focusConversationList: focusConversationList,
      focusMessageField: focusComposer,
      focusNextPane: focusNextPane)
  }

  private func selectConversation(at position: Int) {
    let conversations = environment.listViewModel.conversations
    guard conversations.indices.contains(position) else { return }
    selection = [conversations[position].id]
    sidebarFocusRequest += 1
  }

  /// Steps through what the sidebar shows: the pinned conversation, then the
  /// search matches.
  private func selectConversation(offsetBy offset: Int) {
    let conversations = SidebarContents(
      conversations: environment.listViewModel.conversations, query: searchText,
      pinnedID: pinnedID
    ).all
    // From several selected, step from the topmost one.
    let current = conversations.firstIndex { selection.contains($0.id) }
    guard let position = conversations.index(cycling: offset, from: current) else { return }
    selection = [conversations[position].id]
    sidebarFocusRequest += 1
  }

  private func focusConversationList() {
    focusedPane = .list
  }

  private func focusMessageField() {
    focusedPane = .composer
  }

  /// Our own ⌃Tab order; the system's key-view loop visits these out of order.
  /// Skips the message field when no conversation is selected.
  private func focusNextPane() {
    switch focusedPane {
    case .composer: focusConversationList()
    case .list, nil: sidebarSearchRequest += 1
    case .search:
      if openID == nil { focusConversationList() } else { focusMessageField() }
    }
  }

  private func createConversation() {
    Task {
      if let conversation = await environment.listViewModel.createConversation() {
        newlyCreatedID = conversation.id
        selection = [conversation.id]
        // Untitled won't match a search, so pin it or it'd be invisible.
        pinnedID = conversation.id
      }
    }
  }
}
