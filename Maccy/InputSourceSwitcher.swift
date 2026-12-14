import Carbon.HIToolbox

enum InputSourceSwitcher {
  final class Override {
    nonisolated(unsafe) private var originalSource: TISInputSource?

    fileprivate init(originalSource: TISInputSource?) {
      self.originalSource = originalSource
    }

    func restore() {
      guard let originalSource else { return }
      self.originalSource = nil
      TISSelectInputSource(originalSource)
    }

    deinit {
      if let originalSource {
        TISSelectInputSource(originalSource)
      }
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
