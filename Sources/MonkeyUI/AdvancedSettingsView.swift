import MonkeyCore
import SwiftUI

struct AdvancedSettingsView: View {
  var environment: AppEnvironment
  #if os(macOS)
    @State private var installedPath: String?
  #endif

  var body: some View {
    Form {
      Section("License") {
        Text(licenseText)
      }

      #if os(macOS)
        Section("Command Line Tool") {
          Button("Install Command Line Tool…", action: installCommandLineTool)
          if let installedPath {
            Text("Installed at \(installedPath). Run `monkey` from Terminal.")
              .font(.caption)
              .foregroundStyle(.secondary)
          } else {
            Text("Installs a symlink to the bundled CLI so you can run `monkey` from Terminal.")
              .font(.caption)
              .foregroundStyle(.secondary)
          }
        }
      #endif
    }
    .formStyle(.grouped)
    .scrollDisabled(true)
    .fixedSize(horizontal: false, vertical: true)
    .frame(minWidth: 420, maxWidth: 420, alignment: .top)
  }

  private var licenseURL: URL {
    URL(string: "https://github.com/xoengineering/monkey/blob/main/LICENSE.md")!
  }

  /// Sentence with an inline link; markdown is the simplest way to get one.
  private var licenseText: AttributedString {
    let markdown =
      "Monkey is open source software with [MIT license](\(licenseURL.absoluteString))."
    return (try? AttributedString(markdown: markdown)) ?? AttributedString(markdown)
  }

  #if os(macOS)
    private func installCommandLineTool() {
      do {
        if let path = try CLIInstaller.install() {
          installedPath = path
        }
      } catch {
        environment.errorMessage = error.localizedDescription
      }
    }
  #endif
}
