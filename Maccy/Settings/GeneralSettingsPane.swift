import AppKit
import Defaults
import KeyboardShortcuts
import LaunchAtLogin
import Settings
import SwiftUI
import UniformTypeIdentifiers

struct GeneralSettingsPane: View {
  private let notificationsURL = URL(
    string: "x-apple.systempreferences:com.apple.preference.notifications?id=\(Bundle.main.bundleIdentifier ?? "")"
  )

  @Default(.searchMode) private var searchMode

  @State private var copyModifier = HistoryItemAction.copy.modifierFlags.description
  @State private var pasteModifier = HistoryItemAction.paste.modifierFlags.description
  @State private var pasteWithoutFormatting = HistoryItemAction.pasteWithoutFormatting.modifierFlags.description
  @State private var isImportingMigemoDictionary = false
  @State private var migemoError = ""
  @State private var migemoStatus = MigemoRuntime.dictionaryStatus()

  @State private var updater = SoftwareUpdater()

  var body: some View {
    Settings.Container(contentWidth: 450) {
      Settings.Section(title: "", bottomDivider: true) {
        LaunchAtLogin.Toggle {
          Text("LaunchAtLogin", tableName: "GeneralSettings")
        }
        Toggle(isOn: $updater.automaticallyChecksForUpdates) {
          Text("CheckForUpdates", tableName: "GeneralSettings")
        }
        Button(
          action: { updater.checkForUpdates() },
          label: { Text("CheckNow", tableName: "GeneralSettings") }
        )
      }

      Settings.Section(label: { Text("Open", tableName: "GeneralSettings") }) {
        KeyboardShortcuts.Recorder(for: .popup, onChange: { newShortcut in
          if newShortcut == nil {
            // No shortcut is recorded. Remove keys monitor
            AppState.shared.popup.deinitEventsMonitor()
          } else {
            // User is using shortcut. Ensure keys monitor is initialized
            AppState.shared.popup.initEventsMonitor()
          }
        })
          .help(Text("OpenTooltip", tableName: "GeneralSettings"))
          .accessibilityLabel(Text("Open", tableName: "GeneralSettings"))
      }

      Settings.Section(label: { Text("Pin", tableName: "GeneralSettings") }) {
        KeyboardShortcuts.Recorder(for: .pin)
          .help(Text("PinTooltip", tableName: "GeneralSettings"))
          .accessibilityLabel(Text("Pin", tableName: "GeneralSettings"))
      }
      Settings.Section(label: { Text("Delete", tableName: "GeneralSettings") }
      ) {
        KeyboardShortcuts.Recorder(for: .delete)
          .help(Text("DeleteTooltip", tableName: "GeneralSettings"))
          .accessibilityLabel(Text("Delete", tableName: "GeneralSettings"))
      }
      Settings.Section(
        bottomDivider: true,
        label: { Text("ShowPreview", tableName: "GeneralSettings") }
      ) {
        KeyboardShortcuts.Recorder(for: .togglePreview)
          .help(Text("ShowPreviewTooltip", tableName: "GeneralSettings"))
          .accessibilityLabel(Text("ShowPreview", tableName: "GeneralSettings"))
      }

      Settings.Section(
        bottomDivider: true,
        label: { Text("Search", tableName: "GeneralSettings") }
      ) {
        Picker("", selection: $searchMode) {
          ForEach(Search.Mode.allCases) { mode in
            Text(mode.description)
          }
        }
        .labelsHidden()
        .accessibilityLabel(Text("Search", tableName: "GeneralSettings"))
        .frame(width: 180, alignment: .leading)

        Defaults.Toggle(key: .disableIMEOnOpen) {
          Text("DisableIMEOnOpen", tableName: "GeneralSettings")
        }
        .help(Text("DisableIMEOnOpenTooltip", tableName: "GeneralSettings"))
        .fixedSize()
      }

      Settings.Section(
        bottomDivider: true,
        label: { Text("MigemoDictionary", tableName: "GeneralSettings") }
      ) {
        HStack(spacing: 8) {
          Circle()
            .fill(migemoStatus.isInstalled ? Color.green : Color.red)
            .frame(width: 8, height: 8)
          Text(
            migemoStatus.isInstalled ? "MigemoDictionaryInstalled" : "MigemoDictionaryEmpty",
            tableName: "GeneralSettings"
          )
          Spacer()
        }

        HStack {
          Button(
            migemoStatus.isInstalled ?
              String(localized: "ReplaceMigemoDictionary", table: "GeneralSettings") :
              String(localized: "ImportMigemoDictionary", table: "GeneralSettings")
          ) {
            isImportingMigemoDictionary = true
          }
          Button(String(localized: "MigemoDownloadPage", table: "GeneralSettings")) {
            NSWorkspace.shared.open(MigemoRuntime.dictionaryDownloadPage)
          }
          if migemoStatus.isInstalled {
            Button(String(localized: "RemoveMigemoDictionary", table: "GeneralSettings"), role: .destructive) {
              removeMigemoDictionary()
            }
          }
        }
        Text("MigemoDictionaryHelp", tableName: "GeneralSettings")
          .foregroundStyle(.secondary)
          .controlSize(.small)
          .fixedSize(horizontal: false, vertical: true)
      }

      Settings.Section(
        bottomDivider: true,
        label: { Text("Behavior", tableName: "GeneralSettings") }
      ) {
        Defaults.Toggle(key: .pasteByDefault) {
          Text("PasteAutomatically", tableName: "GeneralSettings")
        }
        .onChange(refreshModifiers)
        .fixedSize()

        Defaults.Toggle(key: .removeFormattingByDefault) {
          Text("PasteWithoutFormatting", tableName: "GeneralSettings")
        }
        .onChange(refreshModifiers)
        .fixedSize()

        Text(String(
          format: NSLocalizedString("Modifiers", tableName: "GeneralSettings", comment: ""),
          copyModifier, pasteModifier, pasteWithoutFormatting
        ))
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(.gray)
        .controlSize(.small)
      }

      Settings.Section(title: "") {
        if let notificationsURL = notificationsURL {
          Link(destination: notificationsURL, label: {
            Text("NotificationsAndSounds", tableName: "GeneralSettings")
          })
        }
      }
    }
    .fileImporter(
      isPresented: $isImportingMigemoDictionary,
      allowedContentTypes: [.data],
      allowsMultipleSelection: false,
      onCompletion: importMigemoDictionary
    )
    .alert(
      Text("MigemoDictionaryError", tableName: "GeneralSettings"),
      isPresented: Binding(
        get: { !migemoError.isEmpty },
        set: { if !$0 { migemoError = "" } }
      )
    ) {
      Button("OK") { migemoError = "" }
    } message: {
      Text(migemoError)
    }
  }

  private func importMigemoDictionary(_ result: Result<[URL], Error>) {
    do {
      guard let url = try result.get().first else { return }
      let hasAccess = url.startAccessingSecurityScopedResource()
      defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
      try MigemoRuntime.importDictionary(from: url)
      refreshMigemo()
    } catch {
      migemoError = error.localizedDescription
    }
  }

  private func removeMigemoDictionary() {
    do {
      try MigemoRuntime.removeDictionary()
      refreshMigemo()
    } catch {
      migemoError = error.localizedDescription
    }
  }

  private func refreshMigemo() {
    migemoStatus = MigemoRuntime.dictionaryStatus()
    History.shared.reloadMigemo()
  }

  private func refreshModifiers(_ sender: Sendable) {
    copyModifier = HistoryItemAction.copy.modifierFlags.description
    pasteModifier = HistoryItemAction.paste.modifierFlags.description
    pasteWithoutFormatting = HistoryItemAction.pasteWithoutFormatting.modifierFlags.description
  }
}

#Preview {
  GeneralSettingsPane()
    .environment(\.locale, .init(identifier: "en"))
}
