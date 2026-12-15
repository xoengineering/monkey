import SwiftUI

struct ComposerView: View {
  var viewModel: ConversationDetailViewModel
  var isSendingDisabled = false
  var focusesOnAppear = false
  /// The height the user dragged to in this window. `nil` means "use the
  /// Starting Height setting", which stays live until the first drag.
  @Binding var height: CGFloat?
  /// Upper bound from the parent, which knows the window's height and how
  /// much of it the message list must keep.
  var maximumHeight: CGFloat
  @AppStorage(GeneralSettings.startingLinesKey)
  private var startingLines = GeneralSettings.defaultStartingLines
  @Environment(\.textScale) private var textScale
  var focusedPane: FocusState<FocusedPane?>.Binding
  @State private var lineHeight: CGFloat = 17

  /// `TextEditor`'s own vertical text-container padding, so N lines of text
  /// fit without a scroll bar.
  private let editorInsets: CGFloat = 10

  var body: some View {
    VStack(spacing: 0) {
      ComposerResizeHandle(
        height: $height, currentHeight: editorHeight,
        range: minimumHeight...max(maximumHeight, minimumHeight))

      HStack(alignment: .bottom, spacing: 8) {
        TextEditor(
          text: Binding(get: { viewModel.composerText }, set: { viewModel.composerText = $0 })
        )
        .font(.body(scaledBy: textScale))
        // Show the window behind instead of the editor's own text background,
        // which is #1E1E1E in dark mode against a #1F2026 window.
        .scrollContentBackground(.hidden)
        .frame(height: editorHeight)
        .background {
          // Measures one line of the editor's font, so the Starting Height
          // setting (in lines) converts to points without hardcoding a size.
          Text("X")
            .font(.body(scaledBy: textScale))
            .hidden()
            .onGeometryChange(
              for: CGFloat.self, of: { $0.size.height }, action: { lineHeight = $0 })
        }
        .focused(focusedPane, equals: .composer)
        .onSubmit(send)
        #if os(macOS)
          .onKeyPress(.return, phases: .down) { press in
            if press.modifiers.contains(.command) {
              send()
              return .handled
            }
            return .ignored
          }
        #endif

        if viewModel.isSending {
          // Plain style: the bordered macOS button ignores font/control size
          // for its icon, so size the label itself.
          Button(action: viewModel.stopSending) {
            Label("Stop", systemImage: "stop.circle.fill")
              .labelStyle(.iconOnly)
              .font(.largeTitle)
          }
          .buttonStyle(.plain)
          .foregroundStyle(Color.accentColor)
        } else {
          Button(action: send) {
            Label("Send", systemImage: "arrow.up.circle.fill")
              .labelStyle(.iconOnly)
              .font(.largeTitle)
          }
          .buttonStyle(.plain)
          .foregroundStyle(Color.accentColor)
          .disabled(
            viewModel.composerText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
      }
      .padding(8)
      .disabled(isSendingDisabled)
    }
    // The detail view is recreated per selected conversation (`.id(conversation.id)`),
    // so this fires on every selection change; the flag limits it to a just-created
    // conversation, leaving sidebar clicks focused in the sidebar. `defaultFocus`
    // alone won't do it: it only resolves initial focus and never takes focus away
    // from a list that already has it.
    .onAppear {
      // A turn later: set during onAppear, focus lands before the new editor is
      // in the window and SwiftUI drops it to nil ~20 ms later.
      if focusesOnAppear { Task { focusedPane.wrappedValue = .composer } }
    }
  }

  private var minimumHeight: CGFloat { lineHeight + editorInsets }

  private var startingHeight: CGFloat { lineHeight * CGFloat(startingLines) + editorInsets }

  /// Clamped every render, so shrinking the window shrinks the composer with
  /// it and one line always stays visible.
  private var editorHeight: CGFloat {
    let requested = height ?? startingHeight
    return max(min(requested, maximumHeight), minimumHeight)
  }

  private func send() {
    viewModel.send()
  }
}
