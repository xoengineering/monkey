import MonkeyCore
import SwiftUI

#if os(macOS)
  import AppKit
#endif

struct StorageSettingsView: View {
  var environment: AppEnvironment

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      // Outside the Form: a grouped Form draws its own container around each
      // row, so a row can't be the whole colored box.
      VStack(alignment: .leading, spacing: 8) {
        Text("Location")
          .font(.headline)
          // Grouped Form headers sit inset from their section's container edge.
          .padding(.leading, 10)
        Group {
          StorageLocationOptionView(
            title: "On This Device",
            description: "Conversations stay only on this device. Nothing leaves it.",
            isSelected: environment.currentLocation == .onDevice,
            select: { switchStorageLocation(to: .onDevice) }
          )
          StorageLocationOptionView(
            title: "iCloud Drive",
            description:
              "Conversations sync via iCloud Drive to your other devices signed into the same"
              + " Apple ID. Monkey itself still never opens a network connection. The system's"
              + " iCloud daemon moves the files.",
            isSelected: environment.currentLocation == .iCloud,
            select: { switchStorageLocation(to: .iCloud) }
          )
        }
        .disabled(environment.isMigrating)

        if environment.isMigrating {
          if let progress = environment.migrationProgress, progress.total > 0 {
            ProgressView(
              "Moving conversations…",
              value: Double(progress.completed), total: Double(progress.total))
          } else {
            ProgressView("Moving conversations…")
          }
        }
      }
      .padding(.horizontal, 20)
      .padding(.top, 20)

      Form {
        Section("Data Folder") {
          Text(environment.store.rootURL.path)
            .font(.caption)
            .foregroundStyle(.secondary)
          #if os(macOS)
            Button("Show Data Folder in Finder") {
              NSWorkspace.shared.activateFileViewerSelecting([environment.store.rootURL])
            }
          #endif
        }
      }
      .formStyle(.grouped)
      .scrollDisabled(true)
    }
    .fixedSize(horizontal: false, vertical: true)
    .frame(minWidth: 420, maxWidth: 420, alignment: .top)
  }

  private func switchStorageLocation(to location: StorageLocation) {
    guard location != environment.currentLocation else { return }
    Task { await environment.switchStorageLocation(to: location) }
  }
}
