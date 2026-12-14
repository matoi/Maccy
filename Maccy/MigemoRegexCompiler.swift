import Darwin
import Foundation

protocol MigemoPatternCompiling {
  func pattern(for query: String) -> String?
}

final class MigemoRegexCompiler: MigemoPatternCompiling {
  private typealias MigemoOpen = @convention(c) (UnsafePointer<CChar>?) -> OpaquePointer?
  private typealias MigemoClose = @convention(c) (OpaquePointer?) -> Void
  private typealias MigemoQuery = @convention(c) (OpaquePointer?, UnsafePointer<UInt8>?) -> UnsafeMutablePointer<UInt8>?
  private typealias MigemoRelease = @convention(c) (OpaquePointer?, UnsafeMutablePointer<UInt8>?) -> Void
  private typealias MigemoIsEnable = @convention(c) (OpaquePointer?) -> Int32

  nonisolated(unsafe) private let handle: UnsafeMutableRawPointer
  nonisolated(unsafe) private let object: OpaquePointer
  private let closeFunction: MigemoClose
  private let queryFunction: MigemoQuery
  private let releaseFunction: MigemoRelease

  init?() {
    guard let libraryPath = Self.libraryPath(),
          let dictionaryPath = Self.dictionaryPath(),
          let handle = dlopen(libraryPath, RTLD_LOCAL | RTLD_NOW) else {
      return nil
    }

    guard let open = Self.symbol(handle, "migemo_open", as: MigemoOpen.self),
          let close = Self.symbol(handle, "migemo_close", as: MigemoClose.self),
          let query = Self.symbol(handle, "migemo_query", as: MigemoQuery.self),
          let release = Self.symbol(handle, "migemo_release", as: MigemoRelease.self),
          let isEnable = Self.symbol(handle, "migemo_is_enable", as: MigemoIsEnable.self) else {
      dlclose(handle)
      return nil
    }
    guard let object = dictionaryPath.withCString({ open($0) }) else {
      dlclose(handle)
      return nil
    }
    guard isEnable(object) != 0 else {
      close(object)
      dlclose(handle)
      return nil
    }

    self.handle = handle
    self.object = object
    self.closeFunction = close
    self.queryFunction = query
    self.releaseFunction = release
  }

  deinit {
    closeFunction(object)
    dlclose(handle)
  }

  func pattern(for query: String) -> String? {
    guard let data = query.data(using: .utf8) else { return nil }
    var bytes = [UInt8](data)
    bytes.append(0)
    guard let pointer = bytes.withUnsafeBufferPointer({ queryFunction(object, $0.baseAddress) }) else {
      return nil
    }
    defer { releaseFunction(object, pointer) }
    return String(cString: pointer)
  }

  private static func libraryPath() -> String? {
    MigemoRuntime.bundledLibraryPath()
  }

  private static func dictionaryPath() -> String? {
    MigemoRuntime.installedDictionaryPath()
  }

  private static func symbol<T>(_ handle: UnsafeMutableRawPointer, _ name: String, as type: T.Type) -> T? {
    guard let raw = dlsym(handle, name) else { return nil }
    return unsafeBitCast(raw, to: type)
  }
}
