/// The window's keyboard-focus targets, owned by `MonkeyRootView` as one
/// `FocusState` so focus rules (Tab out of search → list, ⌘N → composer) can
/// be expressed in one place instead of per-view booleans.
enum FocusedPane: Hashable {
  case composer
  case list
  case search
}
