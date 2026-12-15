import SwiftUI

/// Per-window actions the app-menu commands act on. `MonkeyRootView`
/// publishes one via `.focusedSceneValue`, so ⌘N reaches the key window's
/// own list and selection rather than some global — two windows open means
/// two independent selections, and the command targets whichever is in front.
public struct ConversationActions {
  public var newConversation: () -> Void
  /// Titles in current sidebar order, for the Go menu's ⌘1–⌘9 items.
  public var conversationTitles: [String]
  /// Selects the conversation at a zero-based sidebar position.
  public var selectConversation: (Int) -> Void
  /// Selects the conversation this many sidebar positions away, wrapping
  /// around (⇧⌘[ / ⇧⌘], like browser tabs).
  public var selectAdjacentConversation: (Int) -> Void
  /// Presents and focuses the sidebar's search field (⌘F).
  public var searchConversations: () -> Void
  /// Moves keyboard focus to the sidebar's conversation list (⌘0, ⌥⌘←).
  public var focusConversationList: () -> Void
  /// Moves keyboard focus to the message field (⌘L, ⌥⌘→). Nil when no
  /// conversation is selected, so there's no message field to focus.
  public var focusMessageField: (() -> Void)?
  /// Moves focus one step around search → message field → list (⌃Tab).
  public var focusNextPane: () -> Void
}

/// Actions on the sidebar's selected conversation. Published with
/// `.focusedValue` on the list itself (not the scene), so they exist only
/// while the list has keyboard focus: Return renames a selected row but still
/// inserts a newline in the composer, and ⌘⌫ never deletes a conversation
/// while you're typing a message.
public struct SelectedConversationActions {
  /// How many are selected, for the Delete menu title.
  public var count: Int
  public var delete: () -> Void
  /// Nil with several selected: rename is one at a time.
  public var rename: (() -> Void)?
}

extension FocusedValues {
  @Entry public var conversationActions: ConversationActions?
  @Entry public var selectedConversationActions: SelectedConversationActions?
}
