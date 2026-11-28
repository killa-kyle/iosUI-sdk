import Foundation

public struct BehaviorToast: Identifiable, Sendable, Equatable {
  public let id: String
  public var title: String
  public var message: String?
  public var action: String?
  public let duration: TimeInterval?
  public init(
    _ id: String, title: String, message: String? = nil, action: String? = nil,
    duration: TimeInterval? = 5
  ) {
    self.id = id
    self.title = title
    self.message = message
    self.action = action
    self.duration = duration.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
  }
}

/// A FIFO, single-visible toast queue. Durations start when each toast becomes visible.
public struct ToastQueue: Sendable, Equatable {
  public private(set) var entries: [BehaviorToast] = []
  public private(set) var deadline: TimeInterval?
  public private(set) var isPaused = false
  private var remaining: TimeInterval?
  public init() {}
  public var current: BehaviorToast? { entries.first }

  @discardableResult public mutating func enqueue(_ toast: BehaviorToast, at now: TimeInterval)
    -> Bool
  {
    guard now.isFinite, !entries.contains(where: { $0.id == toast.id }) else { return false }
    entries.append(toast)
    if entries.count == 1 { start(at: now) }
    return true
  }

  @discardableResult public mutating func dismiss(_ id: String, at now: TimeInterval) -> Bool {
    guard now.isFinite, let index = entries.firstIndex(where: { $0.id == id }) else { return false }
    entries.remove(at: index)
    if index == 0 { start(at: now) }
    return true
  }

  @discardableResult public mutating func expire(at now: TimeInterval) -> Bool {
    guard let deadline, now >= deadline, let current else { return false }
    return dismiss(current.id, at: now)
  }

  public mutating func pause(at now: TimeInterval) {
    guard now.isFinite, !isPaused else { return }
    remaining = deadline.map { max(0, $0 - now) }
    deadline = nil
    isPaused = true
  }

  public mutating func resume(at now: TimeInterval) {
    guard now.isFinite, isPaused else { return }
    deadline = remaining.flatMap { end(after: $0, at: now) }
    remaining = nil
    isPaused = false
  }

  private func end(after duration: TimeInterval, at now: TimeInterval) -> TimeInterval? {
    let end = now + duration
    return end.isFinite ? end : nil
  }

  private mutating func start(at now: TimeInterval) {
    let duration = current?.duration
    remaining = isPaused ? duration : nil
    deadline = isPaused ? nil : duration.flatMap { end(after: $0, at: now) }
  }
}
