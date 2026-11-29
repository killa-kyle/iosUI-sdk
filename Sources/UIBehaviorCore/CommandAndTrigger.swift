import Foundation

public struct BehaviorCommand: Identifiable, Sendable, Equatable {
  public let id: String
  public var title: String
  public var keywords: [String]
  public var enabled: Bool
  public var children: [Self]

  public init(
    _ id: String, title: String, keywords: [String] = [], enabled: Bool = true,
    children: [Self] = []
  ) {
    self.id = id
    self.title = title
    self.keywords = keywords
    self.enabled = enabled
    self.children = children
  }
}

/// Each page has its own query and logical focus. Returning restores both.
public struct CommandMenuBehavior: Sendable {
  private struct Page: Sendable {
    var commands: [BehaviorCommand]
    var query = ""
    var focus = FocusNavigation<String>()
  }

  private var pages: [Page]
  public init(_ commands: [BehaviorCommand]) {
    pages = [Page(commands: commands)]
    move(.first)
  }
  public var depth: Int { pages.count - 1 }
  public var query: String { pages.last?.query ?? "" }
  public var focused: String? { pages.last?.focus.focused }
  public var results: [BehaviorCommand] {
    let words = query.split(whereSeparator: \.isWhitespace)
    return (pages.last?.commands ?? []).filter { command in
      words.allSatisfy { word in
        ([command.title] + command.keywords).contains {
          $0.localizedStandardContains(String(word))
        }
      }
    }
  }

  public mutating func search(_ query: String) {
    guard query != self.query else { return }
    pages[depth].query = query
    move(.first)
  }

  public mutating func move(_ direction: FocusNavigation<String>.Movement) {
    let items = results.filter(\.enabled).map(\.id)
    pages[depth].focus.move(direction, order: items)
  }

  /// Returns an action ID, or opens a subpage.
  public mutating func activate(_ id: String? = nil) -> String? {
    guard let item = results.first(where: { $0.id == (id ?? focused) && $0.enabled }) else {
      return nil
    }
    pages[depth].focus.focus(item.id, order: [item.id])
    if item.children.isEmpty { return item.id }
    pages.append(Page(commands: item.children))
    move(.first)
    return nil
  }

  @discardableResult public mutating func back() -> Bool {
    guard depth > 0 else { return false }
    pages.removeLast()
    return true
  }
}

/// A match immediately before a collapsed UTF-16 selection, suitable for native editors.
public struct TriggerMatch: Sendable, Equatable {
  public enum Boundary: Sendable { case start, line, word, anywhere }
  public struct Rule: Sendable {
    public var trigger: String
    public var boundary: Boundary
    public var maxLength: Int
    public init(_ trigger: String, boundary: Boundary = .word, maxLength: Int = 50) {
      self.trigger = trigger
      self.boundary = boundary
      self.maxLength = maxLength
    }
  }

  public let trigger: String
  public let query: String
  public let range: NSRange

  public static func find(in text: String, selection: NSRange, rules: [Rule]) -> Self? {
    guard selection.length == 0, selection.location >= 0,
      selection.location <= text.utf16.count, let caret = Range(selection, in: text)?.lowerBound
    else { return nil }
    let prefix = text[..<caret]
    let locale = Locale(identifier: "en_US_POSIX")
    func folded(_ value: String) -> String {
      value.folding(options: .widthInsensitive, locale: locale)
    }
    var winner: Self?
    for rule in rules where !rule.trigger.isEmpty && rule.maxLength >= 0 {
      // Only inspect the suffix that could contain this bounded query and its trigger.
      let (windowLength, overflow) = rule.maxLength.addingReportingOverflow(rule.trigger.count)
      let window = prefix.suffix(overflow ? prefix.count : windowLength)
      for start in window.indices.reversed() {
        guard
          let end = prefix.index(
            start, offsetBy: rule.trigger.count, limitedBy: prefix.endIndex),
          folded(String(prefix[start..<end])) == folded(rule.trigger)
        else { continue }
        let query = prefix[end...]
        guard query.count <= rule.maxLength,
          query.unicodeScalars.allSatisfy({
            CharacterSet.alphanumerics.contains($0) || CharacterSet.nonBaseCharacters.contains($0)
              || "_-.".unicodeScalars.contains($0)
          })
        else { continue }
        let previous = start == prefix.startIndex ? nil : prefix[prefix.index(before: start)]
        switch rule.boundary {
        case .start: guard previous == nil else { continue }
        case .line: guard previous == nil || previous?.isNewline == true else { continue }
        case .word:
          guard
            previous == nil || previous?.isWhitespace == true
              || previous.map({ "([{\"'\u{FFFC}".contains($0) }) == true
          else { continue }
        case .anywhere: break
        }
        let candidate = Self(
          trigger: rule.trigger, query: String(query), range: NSRange(start..<caret, in: text))
        if let winner,
          winner.range.location > candidate.range.location
            || (winner.range.location == candidate.range.location
              && winner.trigger.count >= candidate.trigger.count)
        {
          break
        }
        winner = candidate
        break
      }
    }
    return winner
  }

  public func replacing(in text: String, with replacement: String) -> (String, NSRange)? {
    guard let replaced = Range(range, in: text) else { return nil }
    return (
      text.replacingCharacters(in: replaced, with: replacement),
      NSRange(location: range.location + replacement.utf16.count, length: 0)
    )
  }
}
