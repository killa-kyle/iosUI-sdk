import SwiftUI
import UIBehaviorCore
import UIBehaviorSwiftUI

struct RemainingCatalog: View {
  let story: ExtendedStory
  @State private var action = "No action"
  @State private var commands = CommandMenuBehavior([
    BehaviorCommand("find", title: "Find a file", keywords: ["search"]),
    BehaviorCommand(
      "projects", title: "Projects",
      children: [
        BehaviorCommand("new-project", title: "New project"),
        BehaviorCommand("archive", title: "Archive project", enabled: false),
      ]),
  ])
  @State private var draft = ""
  @State private var tokens = TokenInput()
  @State private var toasts = ToastQueue()
  @State private var timeline = TimelineBehavior([
    TimelineEvent("done", date: Date(timeIntervalSince1970: 1_791_000_120), title: "Published"),
    TimelineEvent(
      "draft", date: Date(timeIntervalSince1970: 1_791_000_000), title: "Draft created"),
    TimelineEvent("reviewed", date: Date(timeIntervalSince1970: 1_791_000_060), title: "Reviewed"),
  ])
  @State private var waterfall = WaterfallBehavior([
    WaterfallSpan(
      "reply", title: "Generate reply", start: 0, duration: 2.4,
      children: [
        WaterfallSpan("search", title: "Search documents", start: 0.2, duration: 1.1),
        WaterfallSpan("summary", title: "Summarize results", start: 1.3, duration: 0.8),
      ]),
    WaterfallSpan("save", title: "Save reply", start: 2.4, duration: 0.2),
  ])

  var body: some View {
    switch story {
    case .command:
      BehaviorCommandMenu($commands) { action = $0 }
      result
    case .triggerMenu:
      BehaviorTriggerMenu(
        "Write a message", text: $draft,
        rules: [.init("@"), .init("/", boundary: .start)],
        options: { match in
          let candidates =
            match.trigger == "/" ? ["summarize", "review"] : ["Alex Morgan", "Sam Lee"]
          return candidates.filter {
            match.query.isEmpty || $0.localizedStandardContains(match.query)
          }.map { BehaviorToken($0, label: match.trigger + $0) }
        },
        onChoose: { action = $0.label })
      result
    case .tokenInput:
      BehaviorTokenInput($tokens) { label in BehaviorToken(UUID().uuidString, label: label) }
      Text("\(tokens.tokens.count) tokens").accessibilityIdentifier("token-count")
    case .toast:
      Button("Queue notifications") {
        let now = ProcessInfo.processInfo.systemUptime
        toasts.enqueue(
          BehaviorToast("saved", title: "Draft saved", action: "Undo", duration: nil), at: now)
        toasts.enqueue(BehaviorToast("sync", title: "Sync complete", duration: 20), at: now)
      }
      BehaviorToastRegion($toasts) { action = "Undid " + $0 }
      result
    case .timeline:
      BehaviorTimeline($timeline) { action = $0.title }
      result
    case .waterfall:
      BehaviorWaterfall($waterfall)
    default:
      EmptyView()
    }
  }

  private var result: some View {
    Text(action).accessibilityIdentifier("remaining-result")
  }
}
