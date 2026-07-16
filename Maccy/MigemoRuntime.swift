import Foundation

struct MigemoDictionaryStatus: Equatable {
  var isInstalled: Bool
  var modifiedAt: Date?
}

enum MigemoRuntime {
  static let dictionaryDownloadPage = URL(string: "https://skk-dev.github.io/dict/")!
  static let recommendedDictionary = URL(string: "https://skk-dev.github.io/dict/SKK-JISYO.L.gz")!
  static let tableFiles = ["roma2hira.dat", "hira2kata.dat", "han2zen.dat", "zen2han.dat"]

  static func bundledLibraryPath() -> String? {
    let candidates = [
      Bundle.main.privateFrameworksURL?.appendingPathComponent("libmigemo.dylib"),
      Bundle.main.resourceURL?.appendingPathComponent("libmigemo.dylib")
    ].compactMap { $0 }
    return candidates.first { FileManager.default.fileExists(atPath: $0.path) }?.path
  }

  static func installedDictionaryPath() -> String? {
    let directory = dictionaryDirectory()
    let dictionary = directory.appendingPathComponent("migemo-dict")
    let hasTables = tableFiles.allSatisfy {
      FileManager.default.fileExists(atPath: directory.appendingPathComponent($0).path)
    }
    return hasTables && FileManager.default.fileExists(atPath: dictionary.path) ? dictionary.path : nil
  }

  static func dictionaryStatus() -> MigemoDictionaryStatus {
    guard let path = installedDictionaryPath() else {
      return MigemoDictionaryStatus(isInstalled: false, modifiedAt: nil)
    }
    let attributes = try? FileManager.default.attributesOfItem(atPath: path)
    return MigemoDictionaryStatus(
      isInstalled: true,
      modifiedAt: attributes?[.modificationDate] as? Date
    )
  }

  @discardableResult
  static func importDictionary(from sourceURL: URL) throws -> MigemoDictionaryBuildResult {
    let directory = dictionaryDirectory()
    let parent = directory.deletingLastPathComponent()
    let staging = parent.appendingPathComponent("utf-8-import-\(UUID().uuidString)", isDirectory: true)
    let backup = parent.appendingPathComponent("utf-8-backup-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
    defer {
      try? FileManager.default.removeItem(at: staging)
      try? FileManager.default.removeItem(at: backup)
    }

    try installBundledTables(in: staging)
    let result = try MigemoDictionaryBuilder.build(
      fromSKKDictionaryAt: sourceURL,
      writingTo: staging.appendingPathComponent("migemo-dict")
    )
    let hadExistingDictionary = FileManager.default.fileExists(atPath: directory.path)
    if hadExistingDictionary {
      try FileManager.default.moveItem(at: directory, to: backup)
    }
    do {
      try FileManager.default.moveItem(at: staging, to: directory)
      if hadExistingDictionary { try FileManager.default.removeItem(at: backup) }
    } catch {
      if hadExistingDictionary, !FileManager.default.fileExists(atPath: directory.path) {
        try? FileManager.default.moveItem(at: backup, to: directory)
      }
      throw error
    }
    return result
  }

  static func removeDictionary() throws {
    let dictionary = dictionaryDirectory().appendingPathComponent("migemo-dict")
    if FileManager.default.fileExists(atPath: dictionary.path) {
      try FileManager.default.removeItem(at: dictionary)
    }
  }

  private static func dictionaryDirectory() -> URL {
    URL.applicationSupportDirectory
      .appendingPathComponent("Maccy", isDirectory: true)
      .appendingPathComponent("Migemo", isDirectory: true)
      .appendingPathComponent("utf-8", isDirectory: true)
  }

  private static func installBundledTables(in destination: URL) throws {
    guard let resources = Bundle.main.resourceURL else { throw CocoaError(.fileNoSuchFile) }
    let source = resources
      .appendingPathComponent("cmigemo", isDirectory: true)
      .appendingPathComponent("tables", isDirectory: true)
    for name in tableFiles {
      let sourceFile = source.appendingPathComponent(name)
      let destinationFile = destination.appendingPathComponent(name)
      guard FileManager.default.fileExists(atPath: sourceFile.path) else {
        throw CocoaError(.fileNoSuchFile)
      }
      if FileManager.default.fileExists(atPath: destinationFile.path) {
        try FileManager.default.removeItem(at: destinationFile)
      }
      try FileManager.default.copyItem(at: sourceFile, to: destinationFile)
    }
  }
}
