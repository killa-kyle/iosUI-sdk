# Command, trigger, token, toast, timeline, and waterfall

Import `UIBehaviorCore` for the models and `UIBehaviorSwiftUI` for the views.
Keep the state in your SwiftUI view or app store. UIKit apps can host these
views through `BehaviorController`. The catalog has one runnable story per
component in [RemainingCatalog.swift](../Examples/Catalog/RemainingCatalog.swift).

## Search and run commands

```swift
@State private var commands = CommandMenuBehavior([
    BehaviorCommand("find", title: "Find a file", keywords: ["search"]),
    BehaviorCommand("projects", title: "Projects", children: [
        BehaviorCommand("new-project", title: "New project"),
        BehaviorCommand("archive", title: "Archive project", enabled: false)
    ])
])

// In body
BehaviorCommandMenu($commands) { id in
    runCommand(id)
}
```

Search matches words against the title and keywords. Up and Down move the
logical highlight past disabled rows. Return opens a subpage or dispatches
the highlighted action. Back restores the previous page's query and highlight.
Present the menu in your own sheet or navigation flow. Supply unique command
IDs within each page.

## Suggest options at the caret

```swift
@State private var draft = ""

// In body, on iOS
BehaviorTriggerMenu("Write a message", text: $draft,
    rules: [.init("@"), .init("/", boundary: .start)],
    options: { match in
        let names = match.trigger == "/" ? ["review", "summarize"] : ["Alex", "Sam"]
        return names.filter { match.query.isEmpty || $0.localizedStandardContains(match.query) }
            .map { BehaviorToken($0, label: match.trigger + $0) }
    },
    onChoose: { selected in rememberSelection(selected.id) }
)
```

Suggestions appear under the UIKit text field. The adapter reads the native
caret and suppresses suggestions during marked-text composition. Picking an
option replaces the matched text up to the caret, inserts a space, and leaves
the suffix intact. The core matcher accepts a UTF-16 selection, supports
start, line, word and unrestricted boundaries, and matches full-width trigger
characters. Queries are bounded by the rule's maximum length and use word
characters, underscores, hyphens and periods. The SwiftUI adapter is iOS-only,
and the matcher is available to any platform with a native editor.

## Edit text and tokens

```swift
@State private var input = TokenInput()

// In body
BehaviorTokenInput($input) { label in
    BehaviorToken(UUID().uuidString, label: label)
}
```

Token IDs represent references in your app. The adapter commits text from the
last field with Add or Return and exposes each token as a removable native
control. Text runs around the tokens remain independently editable. The Core
model also supports replacing a selection within any run with a token; removing
it joins the surrounding text. The SwiftUI presentation uses separate native
text fields and token controls.

## Notify and undo

```swift
@State private var notifications = ToastQueue()

// From an event handler
notifications.enqueue(
    BehaviorToast("draft-saved", title: "Draft saved", action: "Undo"),
    at: ProcessInfo.processInfo.systemUptime
)

// In body
BehaviorToastRegion($notifications) { id in undoNotification(id) }
```

The queue shows one message at a time. Timing starts when it becomes visible.
Use a consistent monotonic clock, and call `pause(at:)` and `resume(at:)` when
your host wants to hold a message on screen. A nil duration stays visible until
dismissed. The region announces each new toast, exposes an accessible Dismiss
button, and consumes the visible toast before calling its action.

## Show dated events and nested timings

```swift
@State private var history = TimelineBehavior([])
@State private var trace = WaterfallBehavior([])

// In body
BehaviorTimeline($history) { event in showEvent(event.id) }
BehaviorWaterfall($trace)
```

Populate or refresh with `replace(_:)`. Timeline events sort oldest first, and
hardware Up and Down move through the ordered events. Its button callback opens
a selected event. Waterfall spans use seconds on a single shared axis, and tapping
a parent shows or hides its children. Closed parents keep the same axis, so
expansion leaves the other bars in place. Pass stable IDs to retain expansion
and focus when data refreshes. The waterfall is a read-only timing visualization;
the host owns trace collection and provides the hierarchy.
