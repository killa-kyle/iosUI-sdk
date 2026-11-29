import Foundation

public struct TimelineEvent: Identifiable, Sendable, Equatable {
  public let id: String
  public var date: Date
  public var title: String
  public var detail: String?
  public init(_ id: String, date: Date, title: String, detail: String? = nil) {
    self.id = id
    self.date = date
    self.title = title
    self.detail = detail
  }
}

public struct TimelineBehavior: Sendable {
  public private(set) var events: [TimelineEvent] = []
  public private(set) var focus = FocusNavigation<String>(wraps: false)
  public init(_ events: [TimelineEvent]) { replace(events) }
  public mutating func replace(_ events: [TimelineEvent]) {
    var ids: Set<String> = []
    self.events = events.filter {
      $0.date.timeIntervalSinceReferenceDate.isFinite && ids.insert($0.id).inserted
    }
    .sorted { $0.date == $1.date ? $0.id < $1.id : $0.date < $1.date }
    focus.focus(focus.focused, order: self.events.map(\.id))
  }
  public mutating func move(_ direction: FocusNavigation<String>.Movement) -> String? {
    focus.move(direction, order: events.map(\.id))
  }
  public mutating func select(_ id: String) {
    focus.focus(id, order: events.map(\.id))
  }
}

public struct WaterfallSpan: Identifiable, Sendable, Equatable {
  public let id: String
  public var title: String
  public let start: TimeInterval
  public let duration: TimeInterval
  public var children: [Self]
  public init(
    _ id: String, title: String, start: TimeInterval, duration: TimeInterval, children: [Self] = []
  ) {
    self.id = id
    self.title = title
    self.start = start
    self.duration = duration
    self.children = children
  }
  public var end: TimeInterval { start + duration }
}

public struct WaterfallBehavior: Sendable {
  public struct Row: Identifiable, Sendable {
    public let span: WaterfallSpan
    public let depth: Int
    public var id: String { span.id }
  }
  public private(set) var spans: [WaterfallSpan] = []
  public private(set) var expanded: Set<String> = []
  public private(set) var axis: ClosedRange<TimeInterval> = 0...0
  private var parents: Set<String> = []

  public init(_ spans: [WaterfallSpan]) { replace(spans) }

  public mutating func replace(_ spans: [WaterfallSpan]) {
    var ids: Set<String> = []
    var parents: Set<String> = []
    var low = Double.infinity
    var high = -Double.infinity
    func validate(_ spans: [WaterfallSpan]) -> [WaterfallSpan] {
      spans.compactMap { span in
        guard span.start.isFinite, span.duration >= 0, span.end.isFinite,
          ids.insert(span.id).inserted
        else { return nil }
        low = min(low, span.start)
        high = max(high, span.end)
        var item = span
        item.children = validate(span.children)
        if !item.children.isEmpty { parents.insert(item.id) }
        return item
      }
    }
    self.spans = validate(spans)
    self.parents = parents
    expanded.formIntersection(parents)
    axis = low.isFinite ? low...high : 0...0
  }

  public mutating func toggle(_ id: String) {
    guard parents.contains(id) else { return }
    if expanded.remove(id) == nil { expanded.insert(id) }
  }

  public var rows: [Row] {
    var rows: [Row] = []
    func visit(_ spans: [WaterfallSpan], depth: Int) {
      for span in spans {
        rows.append(Row(span: span, depth: depth))
        if expanded.contains(span.id) { visit(span.children, depth: depth + 1) }
      }
    }
    visit(spans, depth: 0)
    return rows
  }

  public func position(of time: TimeInterval) -> Double {
    let extent = axis.upperBound - axis.lowerBound
    guard time.isFinite, extent.isFinite, extent > 0 else { return 0 }
    let clamped = min(axis.upperBound, max(axis.lowerBound, time))
    return (clamped - axis.lowerBound) / extent
  }

  public func placement(for span: WaterfallSpan) -> ClosedRange<Double> {
    let start = position(of: span.start)
    return start...max(start, position(of: span.end))
  }
}
