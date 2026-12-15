import Foundation
import MonkeyCore
import Testing

@testable import MonkeyUI

@Suite struct ConversationMatchingTests {
  let conversations = ["Rain in Rockaway", "Swift focus bugs", "rainbow colors"].map {
    Conversation(
      id: ConversationID(rawValue: $0), title: $0,
      createdAt: Date(timeIntervalSince1970: 0), updatedAt: Date(timeIntervalSince1970: 0))
  }

  @Test func blankQueryMatchesEverything() {
    #expect(conversations.matching("") == conversations)
    #expect(conversations.matching("  ") == conversations)
  }

  @Test func matchesTitlesCaseInsensitively() {
    #expect(conversations.matching("RAIN").map(\.title) == ["Rain in Rockaway", "rainbow colors"])
  }

  @Test func ignoresSurroundingSpaces() {
    #expect(conversations.matching(" focus ").map(\.title) == ["Swift focus bugs"])
  }
}
