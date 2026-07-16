import Carbon.HIToolbox

enum InputSourceSwitcher {
  final class Override {
    private var originalSource: TISInputSource?

    fileprivate init(originalSource: TISInputSource?) {
      self.originalSource = originalSource
    }

    func restore() {
      guard let originalSource else { return }
      self.originalSource = nil
      TISSelectInputSource(originalSource)
    }

    deinit {
      restore()
    }
  }

  static func prepareTemporaryASCIIOverride() -> Override {
    let originalSource = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue()
    return Override(originalSource: originalSource)
  }

  static func disableIME() {
    guard let source = TISCopyCurrentASCIICapableKeyboardInputSource()?.takeRetainedValue() else {
      return
    }
    TISSelectInputSource(source)
  }
}
