import Foundation

/// The on-device model sometimes wraps an entire reply in a ```` ```markdown ````
/// fence, which renders as one big code block. When a body is nothing but
/// such a fence, this returns its contents so they render as markdown.
public enum FencedMarkdown {
  private static let openingTags = ["```markdown", "```md"]
  private static let closingTag = "```"

  public static func unwrapped(_ body: String) -> String {
    let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
    var lines = trimmed.components(separatedBy: "\n")
    guard lines.count >= 2 else { return body }

    let openingLine = lines[0].trimmingCharacters(in: .whitespaces).lowercased()
    let closingLine = lines[lines.count - 1].trimmingCharacters(in: .whitespaces)
    guard openingTags.contains(openingLine), closingLine == closingTag else { return body }

    lines.removeFirst()
    lines.removeLast()
    return lines.joined(separator: "\n")
  }
}
