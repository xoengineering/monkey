import MonkeyCore

extension Array where Element == Conversation {
  /// Title search (v1; message bodies are `monkey search`'s job, PLAN.md §6).
  /// A blank query matches everything.
  func matching(_ query: String) -> [Conversation] {
    let trimmedQuery = query.trimmingCharacters(in: .whitespaces)
    guard !trimmedQuery.isEmpty else { return self }
    return filter { $0.title.localizedCaseInsensitiveContains(trimmedQuery) }
  }
}
