import Foundation
import zlib

struct MigemoDictionaryBuildResult: Equatable {
  var sourceEntries: Int
  var outputEntries: Int
}

enum MigemoDictionaryBuilder {
  private static let maximumDictionarySize = 128 * 1024 * 1024

  static func build(fromSKKDictionaryAt sourceURL: URL, writingTo outputURL: URL) throws
    -> MigemoDictionaryBuildResult {
    let data = try dictionaryData(at: sourceURL)
    let text = try decode(data)
    var entries: [String: [String]] = [:]
    var sourceEntries = 0

    for rawLine in text.components(separatedBy: .newlines) {
      guard let entry = parseSKKEntry(rawLine) else { continue }
      sourceEntries += 1
      entries[entry.key, default: []].append(contentsOf: entry.words)
    }

    let labels = entries.keys.sorted {
      $0.count == $1.count ? $0 < $1 : $0.count > $1.count
    }
    let lines = labels.compactMap { label -> String? in
      var seen = Set<String>()
      let words = entries[label, default: []].filter { seen.insert($0).inserted }
      return words.isEmpty ? nil : ([label] + words).joined(separator: "\t")
    }
    guard !lines.isEmpty else {
      throw CocoaError(.fileReadCorruptFile)
    }

    let dictionary = lines.joined(separator: "\n") + "\n"
    try FileManager.default.createDirectory(
      at: outputURL.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    try dictionary.write(to: outputURL, atomically: true, encoding: .utf8)
    return MigemoDictionaryBuildResult(sourceEntries: sourceEntries, outputEntries: lines.count)
  }

  private static func dictionaryData(at url: URL) throws -> Data {
    guard url.pathExtension.lowercased() == "gz" else {
      let data = try Data(contentsOf: url, options: .mappedIfSafe)
      guard data.count <= maximumDictionarySize else { throw CocoaError(.fileReadTooLarge) }
      return data
    }

    guard let file = url.path.withCString({ path in
      "rb".withCString { mode in gzopen(path, mode) }
    }) else {
      throw CocoaError(.fileReadNoSuchFile)
    }
    defer { gzclose(file) }

    var result = Data()
    var buffer = [UInt8](repeating: 0, count: 64 * 1024)
    while true {
      let count = buffer.withUnsafeMutableBytes { bytes in
        gzread(file, bytes.baseAddress, UInt32(bytes.count))
      }
      guard count >= 0 else { throw CocoaError(.fileReadCorruptFile) }
      guard count > 0 else { break }
      result.append(buffer, count: Int(count))
      guard result.count <= maximumDictionarySize else { throw CocoaError(.fileReadTooLarge) }
    }
    return result
  }

  private static func decode(_ data: Data) throws -> String {
    for encoding in [String.Encoding.utf8, .japaneseEUC, .shiftJIS] {
      if let text = String(data: data, encoding: encoding) {
        return text
      }
    }
    throw CocoaError(.fileReadInapplicableStringEncoding)
  }

  private static func parseSKKEntry(_ rawLine: String) -> (key: String, words: [String])? {
    let line = rawLine.trimmingCharacters(in: .newlines)
    guard !line.isEmpty, !line.hasPrefix(";") else { return nil }
    guard let split = line.firstIndex(where: { $0 == " " || $0 == "\t" }) else { return nil }

    var key = String(line[..<split])
    let valueStart = line[split...].firstIndex(where: { $0 != " " && $0 != "\t" })
    guard let valueStart else { return nil }
    guard let first = key.first, let last = key.last,
          !["<", ">", "?"].contains(first), !["<", ">", "?"].contains(last) else { return nil }

    let hasNumberExpansion = key.contains("#")
    if shouldRemoveOkuri(from: key) { key.removeLast() }
    guard !key.isEmpty else { return nil }

    var body = String(line[valueStart...])
    if body.first == "/" { body.removeFirst() }
    if body.last == "/" { body.removeLast() }
    let words = body.split(separator: "/", omittingEmptySubsequences: false).compactMap { raw -> String? in
      var candidate = String(raw)
      if let annotation = candidate.firstIndex(of: ";") {
        candidate = String(candidate[..<annotation])
      }
      guard !candidate.isEmpty,
            !(candidate.first == "(" && candidate.last == ")"),
            !hasNumberExpansion || !candidate.contains("#") else { return nil }
      return candidate
    }
    return words.isEmpty ? nil : (key.lowercased(), words)
  }

  private static func shouldRemoveOkuri(from key: String) -> Bool {
    guard let last = key.unicodeScalars.last, (97...122).contains(last.value) else { return false }
    return !key.unicodeScalars.allSatisfy { (32...126).contains($0.value) }
  }
}
