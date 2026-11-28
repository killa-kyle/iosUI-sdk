import SwiftUI
import UIBehaviorCore

public struct BehaviorToastRegion: View {
  @Binding private var queue: ToastQueue
  private let onAction: (String) -> Void

  public init(_ queue: Binding<ToastQueue>, onAction: @escaping (String) -> Void = { _ in }) {
    _queue = queue
    self.onAction = onAction
  }

  public var body: some View {
    Group {
      if let toast = queue.current {
        VStack(alignment: .leading, spacing: 8) {
          Text(toast.title).font(.headline)
          if let message = toast.message { Text(message).foregroundStyle(.secondary) }
          HStack {
            if let action = toast.action {
              Button(action) {
                if queue.current?.id == toast.id, queue.dismiss(toast.id, at: now) {
                  onAction(toast.id)
                }
              }
            }
            Spacer()
            Button("Dismiss notification", systemImage: "xmark") {
              queue.dismiss(toast.id, at: now)
            }.labelStyle(.iconOnly)
          }.buttonStyle(.borderless)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .contain)
      }
    }
    .onChange(of: queue.current?.id, initial: true) { _, _ in
      if let toast = queue.current {
        AccessibilityNotification.Announcement(
          [toast.title, toast.message].compactMap { $0 }.joined(separator: "\n")
        ).post()
      }
    }
    .task(id: queue.deadline) {
      guard let deadline = queue.deadline else { return }
      while !Task.isCancelled, queue.deadline == deadline {
        let delay = deadline - now
        if delay <= 0 {
          queue.expire(at: now)
          return
        }
        do { try await Task.sleep(for: .seconds(min(delay, 3600))) } catch { return }
      }
    }
  }

  private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
}
