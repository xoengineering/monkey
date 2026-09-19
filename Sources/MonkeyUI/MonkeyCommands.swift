import SwiftUI

/// App-menu commands. Replaces the default File > New Window (which SwiftUI
/// puts on ⌘N) so ⌘N means "New Conversation" and New Window moves to ⇧⌘N.
public struct MonkeyCommands: Commands {
  @FocusedValue(\.conversationActions) private var conversationActions
  @FocusedValue(\.selectedConversationActions) private var selectedConversationActions
  @Environment(\.openWindow) private var openWindow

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
        selectedConversationActions?.rename()
      }
      .keyboardShortcut(.return, modifiers: [])
      .disabled(selectedConversationActions == nil)
      .labelStyle(.titleAndIcon)

      Button("Delete Conversation…", systemImage: "trash") {
        selectedConversationActions?.delete()
      }
      .keyboardShortcut(.delete, modifiers: .command)
      .disabled(selectedConversationActions == nil)
      .labelStyle(.titleAndIcon)
    }

    #if os(macOS)
      SidebarCommands()
    #endif

    // ⌘1–⌘9 jump by current sidebar position (latest message first), so the
    // numbers follow the order as it changes rather than sticking to a title.
    CommandMenu("Go") {
      ForEach(0..<9, id: \.self) { position in
        Button(goMenuTitle(at: position)) {
          conversationActions?.selectConversation(position)
        }
        .keyboardShortcut(KeyEquivalent(Character(String(position + 1))), modifiers: .command)
        .disabled(position >= (conversationActions?.conversationTitles.count ?? 0))
      }
    }
  }

  private func goMenuTitle(at position: Int) -> String {
    let titles = conversationActions?.conversationTitles ?? []
    guard titles.indices.contains(position) else { return "Conversation \(position + 1)" }
    return titles[position]
  }
}
