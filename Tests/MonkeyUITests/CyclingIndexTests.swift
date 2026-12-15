import Testing

@testable import MonkeyUI

@Suite struct CyclingIndexTests {
  let items = ["a", "b", "c"]

  @Test func stepsForwardAndBack() {
    #expect(items.index(cycling: 1, from: 0) == 1)
    #expect(items.index(cycling: -1, from: 2) == 1)
  }

  @Test func wrapsAroundBothEnds() {
    #expect(items.index(cycling: 1, from: 2) == 0)
    #expect(items.index(cycling: -1, from: 0) == 2)
  }

  @Test func startsAtAnEndWithNoCurrentIndex() {
    #expect(items.index(cycling: 1, from: nil) == 0)
    #expect(items.index(cycling: -1, from: nil) == 2)
  }

  @Test func isNilWhenEmpty() {
    #expect([String]().index(cycling: 1, from: nil) == nil)
  }
}
