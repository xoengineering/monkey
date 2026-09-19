import SwiftUI

/// macOS ignores `.dynamicTypeSize`, so text size is a plain multiplier on
/// the system point sizes, set once at the window root and read by the few
/// views that pick an explicit text style.
extension EnvironmentValues {
  @Entry public var textScale: CGFloat = 1
}

extension Font {
  /// System `.body` (13pt on macOS) at the given scale.
  public static func body(scaledBy scale: CGFloat) -> Font {
    .system(size: 13 * scale)
  }

  /// System `.caption` (10pt on macOS) at the given scale.
  public static func caption(scaledBy scale: CGFloat) -> Font {
    .system(size: 10 * scale)
  }
}
