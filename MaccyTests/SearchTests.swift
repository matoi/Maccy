import AppKit
import Testing
import Defaults
@testable import Maccy

extension SharedStateTests {
  @MainActor
  final class SearchTests {
    let savedSearchMode = Defaults[.searchMode]
    let items: [Search.Searchable]

    init() {
      items = [
        HistoryItemDecorator(Self.historyItemWithTitle("foo bar baz")),
        HistoryItemDecorator(Self.historyItemWithTitle("foo bar zaz")),
        HistoryItemDecorator(Self.historyItemWithTitle("xxx yyy zzz"))
      ]
    }

    deinit {
      Defaults[.searchMode] = savedSearchMode
    }

    @Test("Simple search")
    func simpleSearch() { // swiftlint:disable:this function_body_length
      Defaults[.searchMode] = Search.Mode.exact
      #expect(search("") == [
        Search.SearchResult(score: nil, object: items[0], ranges: []),
        Search.SearchResult(score: nil, object: items[1], ranges: []),
        Search.SearchResult(score: nil, object: items[2], ranges: [])
      ])
      #expect(search("z") == [
        Search.SearchResult(
          score: nil,
          object: items[0],
          ranges: [range(from: 10, to: 10, in: items[0])]
        ),
        Search.SearchResult(
          score: nil,
          object: items[1],
          ranges: [range(from: 8, to: 8, in: items[1])]
        ),
        Search.SearchResult(
          score: nil,
          object: items[2],
          ranges: [range(from: 8, to: 8, in: items[2])]
        )
      ])
      #expect(search("foo") == [
        Search.SearchResult(
          score: nil,
          object: items[0],
          ranges: [range(from: 0, to: 2, in: items[0])]
        ),
        Search.SearchResult(
          score: nil,
          object: items[1],
          ranges: [range(from: 0, to: 2, in: items[1])]
        )
      ])
      #expect(search("za") == [
        Search.SearchResult(
          score: nil,
          object: items[1],
          ranges: [range(from: 8, to: 9, in: items[1])]
        )
      ])
      #expect(search("yyy") == [
        Search.SearchResult(
          score: nil,
          object: items[2],
          ranges: [range(from: 4, to: 6, in: items[2])]
        )
      ])
      #expect(search("fbb") == [])
      #expect(search("m") == [])
    }

    @Test("Fuzzy search")
    func fuzzySearch() { // swiftlint:disable:this function_body_length
      Defaults[.searchMode] = Search.Mode.fuzzy
      #expect(search("") == [
        Search.SearchResult(score: nil, object: items[0], ranges: []),
        Search.SearchResult(score: nil, object: items[1], ranges: []),
        Search.SearchResult(score: nil, object: items[2], ranges: [])
      ])
      #expect(search("z") == [
        Search.SearchResult(
          score: 0.08,
          object: items[1],
          ranges: [range(from: 8, to: 8, in: items[1]), range(from: 10, to: 10, in: items[1])]
        ),
        Search.SearchResult(
          score: 0.08,
          object: items[2],
          ranges: [range(from: 8, to: 10, in: items[2])]
        ),
        Search.SearchResult(
          score: 0.1,
          object: items[0],
          ranges: [range(from: 10, to: 10, in: items[0])]
        )
      ])
      #expect(search("foo") == [
        Search.SearchResult(
          score: 0.0,
          object: items[0],
          ranges: [range(from: 0, to: 2, in: items[0])]
        ),
        Search.SearchResult(
          score: 0.0,
          object: items[1],
          ranges: [range(from: 0, to: 2, in: items[1])]
        )
      ])
      #expect(search("za") == [
        Search.SearchResult(
          score: 0.08,
          object: items[1],
          ranges: [range(from: 5, to: 5, in: items[1]), range(from: 8, to: 9, in: items[1])]
        ),
        Search.SearchResult(
          score: 0.54,
          object: items[0],
          ranges: [range(from: 5, to: 5, in: items[0]), range(from: 9, to: 10, in: items[0])]
        ),
        Search.SearchResult(
          score: 0.58,
          object: items[2],
          ranges: [range(from: 8, to: 10, in: items[2])]
        )
      ])
      #expect(search("yyy") == [
        Search.SearchResult(
          score: 0.04,
          object: items[2],
          ranges: [range(from: 4, to: 6, in: items[2])]
        )
      ])
      #expect(search("fbb") == [
        Search.SearchResult(
          score: 0.6666666666666666,
          object: items[0],
          ranges: [
            range(from: 0, to: 0, in: items[0]),
            range(from: 4, to: 4, in: items[0]),
            range(from: 8, to: 8, in: items[0])
          ]
        ),
        Search.SearchResult(
          score: 0.6666666666666666,
          object: items[1],
          ranges: [range(from: 0, to: 0, in: items[1]), range(from: 4, to: 4, in: items[1])])
      ])
      #expect(search("m") == [])
    }

    @Test("Regexp search")
    func regexpSearch() { // swiftlint:disable:this function_body_length
      Defaults[.searchMode] = Search.Mode.regexp
      #expect(search("") == [
        Search.SearchResult(score: nil, object: items[0], ranges: []),
        Search.SearchResult(score: nil, object: items[1], ranges: []),
        Search.SearchResult(score: nil, object: items[2], ranges: [])
      ])
      #expect(search("z+") == [
        Search.SearchResult(
          score: nil,
          object: items[0],
          ranges: [range(from: 10, to: 10, in: items[0])]
        ),
        Search.SearchResult(
          score: nil,
          object: items[1],
          ranges: [range(from: 8, to: 8, in: items[1])]
        ),
        Search.SearchResult(
          score: nil,
          object: items[2],
          ranges: [range(from: 8, to: 10, in: items[2])]
        )
      ])
      #expect(search("z*") == [
        Search.SearchResult(
          score: nil,
          object: items[0],
          ranges: [range(from: 0, to: -1, in: items[0])]
        ),
        Search.SearchResult(
          score: nil,
          object: items[1],
          ranges: [range(from: 0, to: -1, in: items[1])]
        ),
        Search.SearchResult(
          score: nil,
          object: items[2],
          ranges: [range(from: 0, to: -1, in: items[2])]
        )
      ])
      #expect(search("^foo") == [
        Search.SearchResult(
          score: nil,
          object: items[0], ranges: [range(from: 0, to: 2, in: items[0])]
        ),
        Search.SearchResult(
          score: nil,
          object: items[1], ranges: [range(from: 0, to: 2, in: items[1])]
        )
      ])
      #expect(search(" za") == [
        Search.SearchResult(
          score: nil,
          object: items[1],
          ranges: [range(from: 7, to: 9, in: items[1])]
        )
      ])
      #expect(search("[y]+") == [
        Search.SearchResult(
          score: nil,
          object: items[2],
          ranges: [range(from: 4, to: 6, in: items[2])]
        )
      ])
      #expect(search("fbb") == [])
      #expect(search("m") == [])
    }

    @Test("Migemo search")
    func migemoSearch() {
      Defaults[.searchMode] = Search.Mode.migemo
      let migemoItems = [
        HistoryItemDecorator(Self.historyItemWithTitle("東京の天気")),
        HistoryItemDecorator(Self.historyItemWithTitle("東京都庁")),
        HistoryItemDecorator(Self.historyItemWithTitle("大阪の天気"))
      ]

      let results = Search(migemoCompiler: MigemoCompilerStub(pattern: "東(京|亰)"))
        .search(string: "toukyou", within: migemoItems)

      #expect(results == [
        Search.SearchResult(object: migemoItems[0], ranges: [range(from: 0, to: 1, in: migemoItems[0])]),
        Search.SearchResult(object: migemoItems[1], ranges: [range(from: 0, to: 1, in: migemoItems[1])])
      ])
    }

    @Test("Migemo search falls back to fuzzy search when compiler is unavailable")
    func migemoSearchFallsBackToFuzzySearchWhenCompilerIsUnavailable() {
      Defaults[.searchMode] = Search.Mode.migemo
      let migemoItems = [HistoryItemDecorator(Self.historyItemWithTitle("foo bar baz"))]

      let results = Search(migemoCompiler: MigemoCompilerStub(pattern: nil))
        .search(string: "fbb", within: migemoItems)

      #expect(results == [
        Search.SearchResult(
          score: 0.6666666666666666,
          object: migemoItems[0],
          ranges: [
            range(from: 0, to: 0, in: migemoItems[0]),
            range(from: 4, to: 4, in: migemoItems[0]),
            range(from: 8, to: 8, in: migemoItems[0])
          ]
        )
      ])
    }

    @Test("Migemo search falls back to fuzzy search when there are no matches")
    func migemoSearchFallsBackToFuzzySearchWhenThereAreNoMatches() {
      Defaults[.searchMode] = Search.Mode.migemo
      let migemoItems = [HistoryItemDecorator(Self.historyItemWithTitle("foo bar baz"))]

      let results = Search(migemoCompiler: MigemoCompilerStub(pattern: "東京"))
        .search(string: "fbb", within: migemoItems)

      #expect(results.first?.object == migemoItems[0])
      #expect(results.first?.score == 0.6666666666666666)
    }

    @Test("Migemo search does not merge fuzzy results")
    func migemoSearchDoesNotMergeFuzzyResults() {
      Defaults[.searchMode] = Search.Mode.migemo
      let migemoItems = [
        HistoryItemDecorator(Self.historyItemWithTitle("foo")),
        HistoryItemDecorator(Self.historyItemWithTitle("foo bar baz"))
      ]

      let results = Search(migemoCompiler: MigemoCompilerStub(pattern: "^foo$"))
        .search(string: "fbb", within: migemoItems)

      #expect(results == [
        Search.SearchResult(object: migemoItems[0], ranges: [range(from: 0, to: 2, in: migemoItems[0])])
      ])
    }

    private func search(_ string: String) -> [Search.SearchResult] {
      return Search().search(string: string, within: items)
    }

    // swiftlint:disable:next identifier_name
    private func range(from: Int, to: Int, in item: HistoryItemDecorator) -> Range<String.Index> {
      let startIndex = item.title.startIndex
      let lowerBound = item.title.index(startIndex, offsetBy: from)
      let upperBound = item.title.index(startIndex, offsetBy: to + 1)

      return lowerBound..<upperBound
    }

    private static func historyItemWithTitle(_ value: String?) -> HistoryItem {
      let contents = [
        HistoryItemContent(
          type: NSPasteboard.PasteboardType.string.rawValue,
          value: value?.data(using: .utf8)
        )
      ]
      let item = HistoryItem()
      Storage.shared.context.insert(item)
      item.contents = contents
      item.title = item.generateTitle()

      return item
    }
  }
}

private struct MigemoCompilerStub: MigemoPatternCompiling {
  let pattern: String?

  func pattern(for query: String) -> String? {
    pattern
  }
}

@Suite
@MainActor
struct MigemoDictionaryBuilderTests {
  @Test("Converts SKK dictionary without bundling its source")
  func convertsSKKDictionaryWithoutBundlingItsSource() throws {
    let directory = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let source = directory.appendingPathComponent("SKK-JISYO")
    let destination = directory.appendingPathComponent("migemo-dict")
    try """
    ;; comment
    にほん /日本/二本;annotation/
    めも /メモ/
    にほん /日本/
    """.write(to: source, atomically: true, encoding: .utf8)

    let result = try MigemoDictionaryBuilder.build(
      fromSKKDictionaryAt: source,
      writingTo: destination
    )

    #expect(result.sourceEntries == 3)
    #expect(result.outputEntries == 2)
    #expect(try String(contentsOf: destination, encoding: .utf8) == "にほん\t日本\t二本\nめも\tメモ\n")
  }
}

@Suite
@MainActor
struct PinReorderDragTests {
  @Test("Uses bundle identifier for pin reorder UTType")
  func usesBundleIdentifierForPinReorderUTType() {
    #expect(
      PinReorderDrag.contentTypeIdentifier(bundleIdentifier: "com.example.MaccyMigemo")
        == "com.example.MaccyMigemo.pin-reorder"
    )
    #expect(
      PinReorderDrag.contentTypeIdentifier(bundleIdentifier: nil)
        == "org.p0deje.Maccy.pin-reorder"
    )
    #expect(PinReorderDrag.contentType.identifier == PinReorderDrag.contentTypeIdentifier)
  }
}
