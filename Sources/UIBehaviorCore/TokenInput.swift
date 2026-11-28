import Foundation

public struct BehaviorToken: Identifiable, Sendable, Equatable {
  public let id: String
  public var label: String
  public init(_ id: String, label: String) {
    self.id = id
    self.label = label
  }
}

/// A sequence of editable text runs separated by tokens with stable IDs.
public struct TokenInput: Sendable, Equatable {
  public private(set) var tokens: [BehaviorToken] = []
  public private(set) var textRuns: [String]
  public init(_ text: String = "") { textRuns = [text] }

  public mutating func edit(_ text: String, run: Int) {
    guard textRuns.indices.contains(run) else { return }
    textRuns[run] = text
  }

  @discardableResult public mutating func insert(
    _ token: BehaviorToken, run: Int, replacing range: NSRange
  ) -> Bool {
    guard textRuns.indices.contains(run), !tokens.contains(where: { $0.id == token.id }),
      range.location >= 0, range.length >= 0,
      range.location <= textRuns[run].utf16.count,
      range.length <= textRuns[run].utf16.count - range.location,
      let edit = Range(range, in: textRuns[run])
    else { return false }
    let text = textRuns[run]
    textRuns[run] = String(text[..<edit.lowerBound])
    textRuns.insert(String(text[edit.upperBound...]), at: run + 1)
    tokens.insert(token, at: run)
    return true
  }

  @discardableResult public mutating func remove(_ id: String) -> Bool {
    guard let index = tokens.firstIndex(where: { $0.id == id }) else { return false }
    tokens.remove(at: index)
    textRuns[index] += textRuns[index + 1]
    textRuns.remove(at: index + 1)
    return true
  }
}
