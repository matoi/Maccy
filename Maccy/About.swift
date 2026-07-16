import Cocoa

class About {
  private let familyCredits = NSAttributedString(
    string: "Special thank you to Tonia, Anna & Guy! ❤️",
    attributes: [NSAttributedString.Key.foregroundColor: NSColor.labelColor]
  )

  private var kossCredits: NSMutableAttributedString {
    let string = NSMutableAttributedString(string: "Kudos to Sasha Koss for help! 🏂",
                                           attributes: [NSAttributedString.Key.foregroundColor: NSColor.labelColor])
    string.addAttribute(.link, value: "https://koss.nocorp.me", range: NSRange(location: 9, length: 10))
    return string
  }

  private var links: NSMutableAttributedString {
    let links = NSMutableAttributedString(string: "Migemo fork: ", attributes: textAttributes)
    links.append(link("GitHub", to: "https://github.com/matoi/Maccy/tree/feature/migemo-search"))
    links.append(NSAttributedString(string: "\nOriginal Maccy: ", attributes: textAttributes))
    links.append(link("Website", to: "https://maccy.app"))
    links.append(NSAttributedString(string: " │ ", attributes: textAttributes))
    links.append(link("GitHub", to: "https://github.com/p0deje/Maccy"))
    return links
  }

  private var textAttributes: [NSAttributedString.Key: Any] {
    [.foregroundColor: NSColor.labelColor]
  }

  private func link(_ title: String, to destination: String) -> NSAttributedString {
    NSAttributedString(string: title, attributes: textAttributes.merging([.link: destination]) { _, new in new })
  }

  private var credits: NSMutableAttributedString {
    let credits = NSMutableAttributedString(string: "",
                                            attributes: [NSAttributedString.Key.foregroundColor: NSColor.labelColor])
    credits.append(links)
    credits.append(NSAttributedString(string: "\n\n"))
    credits.append(kossCredits)
    credits.append(NSAttributedString(string: "\n"))
    credits.append(familyCredits)
    credits.setAlignment(.center, range: NSRange(location: 0, length: credits.length))
    return credits
  }

  @objc
  func openAbout(_ sender: NSMenuItem?) {
    NSApp.activate(ignoringOtherApps: true)
    NSApp.orderFrontStandardAboutPanel(options: [
      NSApplication.AboutPanelOptionKey.applicationName: "Maccy Migemo",
      NSApplication.AboutPanelOptionKey.credits: credits
    ])
  }
}
