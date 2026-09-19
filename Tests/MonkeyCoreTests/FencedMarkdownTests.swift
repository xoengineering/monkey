import Testing

@testable import MonkeyCore

@Suite struct FencedMarkdownTests {
  @Test func unwrapsABodyThatIsEntirelyAMarkdownFence() {
    let body = """
      ```markdown
      # Title

      **Bold** and a list:
      - one
      - two
      ```
      """

    let unwrapped = FencedMarkdown.unwrapped(body)

    #expect(
      unwrapped == """
        # Title

        **Bold** and a list:
        - one
        - two
        """)
  }

  @Test func acceptsTheMdTagAndSurroundingWhitespace() {
    let body = "\n```md\nHello **there**.\n```\n\n"

    #expect(FencedMarkdown.unwrapped(body) == "Hello **there**.")
  }

  @Test func leavesOtherLanguagesAlone() {
    let body = "```swift\nlet x = 1\n```"

    #expect(FencedMarkdown.unwrapped(body) == body)
  }

  @Test func leavesAnUntaggedFenceAlone() {
    let body = "```\nplain code\n```"

    #expect(FencedMarkdown.unwrapped(body) == body)
  }

  @Test func leavesProseThatMerelyContainsAMarkdownFenceAlone() {
    let body = "Here is an example:\n\n```markdown\n# Heading\n```\n\nThat's it."

    #expect(FencedMarkdown.unwrapped(body) == body)
  }

  @Test func leavesAnUnterminatedFenceAlone() {
    let body = "```markdown\n# Still streaming"

    #expect(FencedMarkdown.unwrapped(body) == body)
  }
}
