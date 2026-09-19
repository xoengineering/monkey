import SwiftUI

/// `UserDefaults` keys and defaults for the General settings tab.
public enum GeneralSettings {
  /// Instructions offered to new conversations.
  public static let defaultInstructionsKey = "defaultInstructions"
  /// The composer's starting height, in lines of text.
  public static let startingLinesKey = "composerStartingLines"
  public static let defaultStartingLines = 3
  public static let startingLinesRange = 1...6
  /// Text size, as an index into `textScales`. The General slider and
  /// View > Make Text Bigger/Smaller (⌘+/⌘−) both move it.
  public static let textSizeStepKey = "textSizeStep"
  public static let defaultTextSizeStep = 0
  /// Multipliers on the system point sizes (see `TextScale.swift`); 1 is
  /// today's size and the floor. Dynamic Type would be the natural fit, but
  /// macOS ignores `.dynamicTypeSize`.
  public static let textScales: [CGFloat] = [1, 1.15, 1.3, 1.5, 1.75, 2]
}
