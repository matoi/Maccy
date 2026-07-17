import AppKit

struct Accessibility {
  private static var alert: NSAlert {
    let alert = NSAlert()
    alert.alertStyle = .warning
    alert.messageText = NSLocalizedString("accessibility_alert_message", comment: "")
    alert.informativeText = NSLocalizedString("accessibility_alert_comment", comment: "")
      .replacingOccurrences(
        of: "{settings}",
        with: NSLocalizedString("system_settings_name", comment: "")
      )
      .replacingOccurrences(
        of: "{pane}",
        with: NSLocalizedString("system_settings_pane", comment: "")
      )
    alert.addButton(withTitle: NSLocalizedString("accessibility_alert_deny", comment: ""))
    alert.addButton(withTitle: NSLocalizedString("accessibility_alert_open", comment: ""))
    alert.icon = NSImage(named: "NSSecurity")
    return alert
  }

  private static var allowed: Bool { AXIsProcessTrustedWithOptions(nil) }
  private static var isShowingAlert = false
  private static let settingsURL = URL(
    string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
  )

  @discardableResult
  static func check() -> Bool {
    guard !allowed else {
      return true
    }

    showAlert()
    return false
  }

  private static func showAlert() {
    guard !isShowingAlert else { return }
    isShowingAlert = true

    // Show the alert asynchronously so the popup can finish closing first.
    DispatchQueue.main.async {
      defer { isShowingAlert = false }
      if alert.runModal() == .alertSecondButtonReturn,
         let settingsURL {
        NSWorkspace.shared.open(settingsURL)
      }
    }
  }
}
