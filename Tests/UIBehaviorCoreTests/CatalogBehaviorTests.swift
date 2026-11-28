import UIBehaviorCore
import XCTest

final class CatalogBehaviorTests: XCTestCase {
  func testCommandSearchAndPageRestoration() {
    var menu = CommandMenuBehavior([
      BehaviorCommand("disabled", title: "Projects old", enabled: false),
      BehaviorCommand(
        "projects", title: "Projects", keywords: ["Workspace"],
        children: [
          BehaviorCommand("create", title: "Create")
        ]),
    ])
    menu.search("projects work")
    XCTAssertEqual(menu.results.map(\.id), ["projects"])
    XCTAssertNil(menu.activate())
    XCTAssertEqual(menu.depth, 1)
    XCTAssertEqual(menu.activate(), "create")
    XCTAssertTrue(menu.back())
    XCTAssertEqual(menu.query, "projects work")
    XCTAssertEqual(menu.focused, "projects")
    menu.search("projects")
    XCTAssertNil(menu.activate("disabled"))
    XCTAssertEqual(menu.focused, "projects")
  }

  func testCaretTriggerUsesUTF16AndRespectsBoundaries() throws {
    let text = "🙂 @alex suffix"
    let rules: [TriggerMatch.Rule] = [.init("@"), .init("/", boundary: .line)]
    let selection = NSRange(location: "🙂 @al".utf16.count, length: 0)
    let match = try XCTUnwrap(TriggerMatch.find(in: text, selection: selection, rules: rules))
    XCTAssertEqual(match.query, "al")
    XCTAssertEqual(match.range, NSRange(location: 3, length: 3))
    let edit = try XCTUnwrap(match.replacing(in: text, with: "Sam"))
    XCTAssertEqual(edit.0, "🙂 Samex suffix")
    XCTAssertEqual(edit.1.location, 6)
    for rejected in ["hi@example.com", "text /run"] {
      XCTAssertNil(
        TriggerMatch.find(
          in: rejected, selection: NSRange(location: rejected.utf16.count, length: 0), rules: rules)
      )
    }
    let wide = "hello ＠優"
    XCTAssertEqual(
      TriggerMatch.find(
        in: wide, selection: NSRange(location: wide.utf16.count, length: 0), rules: rules)?.query,
      "優")
    XCTAssertNil(
      TriggerMatch.find(in: text, selection: NSRange(location: 1, length: 0), rules: rules))
  }

  func testTokenEditsPreserveSurroundingTextAndRejectDuplicateIDs() {
    var input = TokenInput("🙂 before SELECT after")
    let token = BehaviorToken("file", label: "File")
    let edit = (input.textRuns[0] as NSString).range(of: "SELECT")
    XCTAssertTrue(input.insert(token, run: 0, replacing: edit))
    XCTAssertEqual(input.textRuns, ["🙂 before ", " after"])
    XCTAssertFalse(input.insert(token, run: 1, replacing: NSRange(location: 0, length: 0)))
    XCTAssertFalse(
      input.insert(BehaviorToken("missing", label: "Missing"), run: 3, replacing: edit))
    input.edit(" end", run: 1)
    XCTAssertTrue(input.remove("file"))
    XCTAssertEqual(input.textRuns, ["🙂 before  end"])
  }

  func testToastStartsWhenVisibleAndPreservesRemainderAcrossPause() {
    var queue = ToastQueue()
    XCTAssertTrue(queue.enqueue(BehaviorToast("a", title: "First", duration: 4), at: 10))
    XCTAssertTrue(queue.enqueue(BehaviorToast("b", title: "Second", duration: 2), at: 11))
    queue.pause(at: 12)
    XCTAssertFalse(queue.expire(at: 19))
    queue.resume(at: 20)
    XCTAssertEqual(queue.deadline, 22)
    XCTAssertTrue(queue.expire(at: 22))
    XCTAssertEqual(queue.current?.id, "b")
    XCTAssertEqual(queue.deadline, 24)
    XCTAssertFalse(queue.dismiss("a", at: 23))
    XCTAssertTrue(queue.expire(at: 24))
    XCTAssertNil(queue.current)
  }

  func testTimelinePreservesFocusedEventWhenEventsReorder() {
    let earlier = TimelineEvent("early", date: Date(timeIntervalSince1970: 10), title: "Early")
    let later = TimelineEvent("late", date: Date(timeIntervalSince1970: 20), title: "Late")
    var timeline = TimelineBehavior([later, earlier])
    XCTAssertEqual(timeline.move(.next), "early")
    XCTAssertEqual(timeline.move(.next), "late")
    timeline.replace([earlier, later])
    XCTAssertEqual(timeline.focus.focused, "late")
    timeline.replace([earlier])
    XCTAssertNil(timeline.focus.focused)
  }

  func testWaterfallSharesAxisAcrossCollapsedAndExpandedSpans() throws {
    let child = WaterfallSpan("child", title: "Child", start: 11, duration: 2)
    let root = WaterfallSpan("root", title: "Root", start: 10, duration: 2, children: [child])
    let last = WaterfallSpan("last", title: "Last", start: 13, duration: 1)
    var chart = WaterfallBehavior([
      root, last, WaterfallSpan("bad", title: "Bad", start: .nan, duration: 1),
    ])
    XCTAssertEqual(chart.axis, 10...14)
    XCTAssertEqual(chart.rows.map(\.id), ["root", "last"])
    chart.toggle("root")
    XCTAssertEqual(chart.rows.map(\.id), ["root", "child", "last"])
    XCTAssertEqual(chart.placement(for: child), 0.25...0.75)
    XCTAssertEqual(chart.rows[1].depth, 1)
    chart.replace([last])
    XCTAssertTrue(chart.expanded.isEmpty)
  }
}
