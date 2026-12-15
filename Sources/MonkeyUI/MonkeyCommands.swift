import SwiftUI

/// App-menu commands. Replaces the default File > New Window (which SwiftUI
/// puts on ⌘N) so ⌘N means "New Conversation" and New Window moves to ⇧⌘N.
public struct MonkeyCommands: Commands {
  @FocusedValue(\.conversationActions) private var conversationActions
  @FocusedValue(\.selectedConversationActions) private var selectedConversationActions
  @Environment(\.openWindow) private var openWindow
  @AppStorage(GeneralSettings.textSizeStepKey)
  private var textSizeStep = GeneralSettings.defaultTextSizeStep

  public init() {}

  public var body: some Commands {
    // One group: a separate `CommandGroup(after: .newItem)` alongside this
    // replacement rendered as a bare separator with its buttons dropped.
    CommandGroup(replacing: .newItem) {
      Button("New Conversation", systemImage: "square.and.pencil") {
        conversationActions?.newConversation()
      }
      .keyboardShortcut("n", modifiers: .command)
      .disabled(conversationActions == nil)
      .labelStyle(.titleAndIcon)

      #if os(macOS)
        Button("New Window", systemImage: "macwindow.badge.plus") {
          openWindow(id: MonkeyRootView.windowID)
        }
        .keyboardShortcut("n", modifiers: [.command, .shift])
        .labelStyle(.titleAndIcon)
      #endif

      Divider()

      Button("Rename Conversation", systemImage: "pencil") {
        selectedConversationActions?.rename?()
      }
      .keyboardShortcut(.return, modifiers: [])
      .disabled(selectedConversationActions?.rename == nil)
      .labelStyle(.titleAndIcon)

      Button(deleteTitle, systemImage: "trash") {
        selectedConversationActions?.delete()
      }
      .keyboardShortcut(.delete, modifiers: .command)
      .disabled(selectedConversationActions == nil)
      .labelStyle(.titleAndIcon)
    }

    #if os(macOS)
      SidebarCommands()
    #endif

    CommandGroup(after: .textEditing) {
      Button("Search Conversations", systemImage: "magnifyingglass") {
        conversationActions?.searchConversations()
      }
      .keyboardShortcut("f", modifiers: .command)
      .disabled(conversationActions == nil)
      .labelStyle(.titleAndIcon)
    }

    // App-wide and persisted: these move the same setting as the General
    // tab's Text Size slider.
    CommandGroup(after: .sidebar) {
      Divider()
      Button("Make Text Bigger") { stepTextSize(by: 1) }
        .keyboardShortcut("+", modifiers: .command)
      Button("Make Text Smaller") { stepTextSize(by: -1) }
        .keyboardShortcut("-", modifiers: .command)
    }

    // ⌘1–⌘9 jump by current sidebar position (latest message first), so the
    // numbers follow the order as it changes rather than sticking to a title.
    CommandMenu("Go") {
      // ⌥⌘← / ⌥⌘→ do the same from MonkeyRootView; a menu item holds one
      // shortcut only.
      Button("Conversation List") {
        conversationActions?.focusConversationList()
      }
      .keyboardShortcut("0", modifiers: .command)
      .disabled(conversationActions == nil)

      Button("Message Field") {
        conversationActions?.focusMessageField?()
      }
      .keyboardShortcut("l", modifiers: .command)
      .disabled(conversationActions?.focusMessageField == nil)

      Button("Next Pane") {
        conversationActions?.focusNextPane()
      }
      .keyboardShortcut(.tab, modifiers: .control)
      .disabled(conversationActions == nil)

      Divider()

      Button("Previous Conversation") {
        conversationActions?.selectAdjacentConversation(-1)
      }
      .keyboardShortcut("[", modifiers: [.command, .shift])
      .disabled(conversationActions?.conversationTitles.isEmpty ?? true)

      Button("Next Conversation") {
        conversationActions?.selectAdjacentConversation(1)
      }
      .keyboardShortcut("]", modifiers: [.command, .shift])
      .disabled(conversationActions?.conversationTitles.isEmpty ?? true)

      Divider()

      ForEach(0..<9, id: \.self) { position in
        Button(goMenuTitle(at: position)) {
          conversationActions?.selectConversation(position)
        }
        .keyboardShortcut(KeyEquivalent(Character(String(position + 1))), modifiers: .command)
        .disabled(position >= (conversationActions?.conversationTitles.count ?? 0))
      }
    }
  }

  private var deleteTitle: String {
    let count = selectedConversationActions?.count ?? 1
    return count > 1 ? "Delete \(count) Conversations…" : "Delete Conversation…"
  }

  private func stepTextSize(by delta: Int) {
    let last = GeneralSettings.textScales.count - 1
    textSizeStep = min(max(textSizeStep + delta, 0), last)
  }

  private func goMenuTitle(at position: Int) -> String {
    let titles = conversationActions?.conversationTitles ?? []
    guard titles.indices.contains(position) else { return "Conversation \(position + 1)" }
    return titles[position]
  }
}
