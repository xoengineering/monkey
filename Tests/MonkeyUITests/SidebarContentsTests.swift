import Foundation
import MonkeyCore
import Testing

@testable import MonkeyUI

@Suite struct SidebarContentsTests {
  let conversations = ["what is this", "capi one", "capi two"].map {
    Conversation(
      id: ConversationID(rawValue: $0), title: $0,
      createdAt: Date(timeIntervalSince1970: 0), updatedAt: Date(timeIntervalSince1970: 0))
  }
  let current = ConversationID(rawValue: "what is this")

  @Test func noQueryShowsEverythingUnpinned() {
    let contents = SidebarContents(conversations: conversations, query: "", pinnedID: current)
    #expect(contents.pinned == nil)
    #expect(contents.matches == conversations)
  }

  @Test func pinsTheConversationTheFilterHides() {
    let contents = SidebarContents(conversations: conversations, query: "capi", pinnedID: current)
    #expect(contents.pinned?.id == current)
    #expect(contents.matches.map(\.title) == ["capi one", "capi two"])
  }

  @Test func doesNotPinAConversationThatMatches() {
    let contents = SidebarContents(conversations: conversations, query: "what", pinnedID: current)
    #expect(contents.pinned == nil)
    #expect(contents.matches.map(\.title) == ["what is this"])
  }

  @Test func doesNotPinAMissingConversation() {
    let contents = SidebarContents(
      conversations: conversations, query: "capi", pinnedID: ConversationID(rawValue: "deleted"))
    #expect(contents.pinned == nil)
  }

  @Test func allListsThePinnedConversationFirst() {
    let contents = SidebarContents(conversations: conversations, query: "capi", pinnedID: current)
    #expect(contents.all.map(\.title) == ["what is this", "capi one", "capi two"])
  }
}
