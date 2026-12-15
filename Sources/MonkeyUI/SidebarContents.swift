import MonkeyCore

/// What the sidebar shows: the conversations matching the search, plus the
/// pinned one (open when the search began) at the top if the search hides it,
/// so filtering never takes away the conversation you're in.
struct SidebarContents {
  let pinned: Conversation?
  let matches: [Conversation]

  init(conversations: [Conversation], query: String, pinnedID: ConversationID?) {
    let matches = conversations.matching(query)
    let isFiltering = !query.trimmingCharacters(in: .whitespaces).isEmpty
    let hidden = conversations.first { $0.id == pinnedID && !matches.contains($0) }
    self.matches = matches
    self.pinned = isFiltering ? hidden : nil
  }

  /// Top to bottom, as ⇧⌘[ / ⇧⌘] step through them.
  var all: [Conversation] {
    guard let pinned else { return matches }
    return [pinned] + matches
  }
}
