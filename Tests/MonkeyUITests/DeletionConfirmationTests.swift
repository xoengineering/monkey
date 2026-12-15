import Foundation
import MonkeyCore
import Testing

@testable import MonkeyUI

@Suite struct DeletionConfirmationTests {
  func conversations(_ titles: String...) -> [Conversation] {
    titles.map {
      Conversation(
        id: ConversationID(rawValue: $0), title: $0,
        createdAt: Date(timeIntervalSince1970: 0), updatedAt: Date(timeIntervalSince1970: 0))
    }
  }

  @Test func namesASingleConversation() {
    let confirmation = DeletionConfirmation(conversations: conversations("Rain"))
    #expect(confirmation.title == "Delete “Rain”?")
    #expect(confirmation.message == "Its messages are deleted from disk. This can’t be undone.")
  }

  @Test func countsSeveralConversations() {
    let confirmation = DeletionConfirmation(conversations: conversations("Rain", "Capi", "Focus"))
    #expect(confirmation.title == "Delete 3 Conversations?")
    #expect(confirmation.message == "Their messages are deleted from disk. This can’t be undone.")
  }
}
