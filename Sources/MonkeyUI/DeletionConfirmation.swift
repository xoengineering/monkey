import MonkeyCore

/// The conversations waiting on the delete alert, and its wording: one is
/// named, several are counted.
struct DeletionConfirmation {
  let conversations: [Conversation]

  var title: String {
    guard conversations.count == 1, let only = conversations.first else {
      return "Delete \(conversations.count) Conversations?"
    }
    return "Delete “\(only.title)”?"
  }

  var message: String {
    let owner = conversations.count == 1 ? "Its" : "Their"
    return "\(owner) messages are deleted from disk. This can’t be undone."
  }
}
