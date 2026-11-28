import XCTest

final class RemainingCatalogTests: XCTestCase {
  private func launch(_ story: String) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = ["--story", story]
    app.launch()
    return app
  }

  private func expect(_ element: XCUIElement, label: String) {
    let state = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "label == %@", label), object: element)
    XCTAssertEqual(XCTWaiter.wait(for: [state], timeout: 5), .completed)
  }

  func testCommandAndCaretTrigger() {
    continueAfterFailure = false
    let command = launch("command")
    let search = command.textFields["Search commands"]
    XCTAssertTrue(search.waitForExistence(timeout: 5))
    search.tap()
    search.typeText("proj")
    command.buttons["Projects"].tap()
    XCTAssertTrue(command.buttons["New project"].waitForExistence(timeout: 5))
    XCTAssertFalse(command.buttons["Archive project"].isEnabled)
    command.buttons["Back"].tap()
    XCTAssertEqual(search.value as? String, "proj")
    command.buttons["Projects"].tap()
    command.buttons["New project"].tap()
    expect(command.staticTexts["remaining-result"], label: "new-project")
    command.terminate()

    let trigger = launch("triggerMenu")
    defer { trigger.terminate() }
    let draft = trigger.textFields["Write a message"]
    XCTAssertTrue(draft.waitForExistence(timeout: 5))
    draft.tap()
    draft.typeText("Hi @al")
    let option = trigger.buttons["@Alex Morgan"]
    XCTAssertTrue(option.waitForExistence(timeout: 5))
    option.tap()
    expect(trigger.staticTexts["remaining-result"], label: "@Alex Morgan")
    XCTAssertEqual(draft.value as? String, "Hi @Alex Morgan ")
  }

  func testTokenEditingAndToastQueue() {
    continueAfterFailure = false
    let token = launch("tokenInput")
    let field = token.textFields["Add token or text"]
    XCTAssertTrue(field.waitForExistence(timeout: 5))
    field.tap()
    field.typeText("Design")
    token.buttons["Add token"].tap()
    expect(token.staticTexts["token-count"], label: "1 tokens")
    token.buttons["Remove Design"].tap()
    expect(token.staticTexts["token-count"], label: "0 tokens")
    token.terminate()

    let toast = launch("toast")
    defer { toast.terminate() }
    toast.buttons["Queue notifications"].tap()
    XCTAssertTrue(toast.staticTexts["Draft saved"].waitForExistence(timeout: 5))
    XCTAssertFalse(toast.staticTexts["Sync complete"].exists)
    toast.buttons["Undo"].tap()
    expect(toast.staticTexts["remaining-result"], label: "Undid saved")
    XCTAssertTrue(toast.staticTexts["Sync complete"].waitForExistence(timeout: 5))
    toast.buttons["Dismiss notification"].tap()
    XCTAssertTrue(toast.staticTexts["Sync complete"].waitForNonExistence(timeout: 5))
  }

  func testTimelineAndWaterfall() {
    continueAfterFailure = false
    let timeline = launch("timeline")
    let draft = timeline.staticTexts["Draft created"]
    let published = timeline.staticTexts["Published"]
    XCTAssertTrue(draft.waitForExistence(timeout: 5))
    XCTAssertLessThan(draft.frame.minY, published.frame.minY)
    published.tap()
    expect(timeline.staticTexts["remaining-result"], label: "Published")
    timeline.terminate()

    let waterfall = launch("waterfall")
    defer { waterfall.terminate() }
    let root = waterfall.buttons.containing(.staticText, identifier: "Generate reply").firstMatch
    XCTAssertTrue(root.waitForExistence(timeout: 5))
    XCTAssertFalse(waterfall.staticTexts["Search documents"].exists)
    root.tap()
    XCTAssertTrue(waterfall.staticTexts["Search documents"].waitForExistence(timeout: 5))
    root.tap()
    XCTAssertTrue(waterfall.staticTexts["Search documents"].waitForNonExistence(timeout: 5))
  }
}
