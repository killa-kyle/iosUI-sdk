import XCTest

@MainActor final class UpstreamExampleTests: XCTestCase {
  private func launch(_ story: String) -> XCUIApplication {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["--story", story, "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
    app.launch()
    return app
  }

  private func expectLabel(_ element: XCUIElement, _ label: String) {
    let predicate = NSPredicate(format: "label == %@", label)
    let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
    XCTAssertEqual(
      XCTWaiter.wait(for: [expectation], timeout: 5), .completed,
      "Expected \(label), got \(element.label)")
  }

  func testInboxSelectionSwipeAndUndo() {
    let app = launch("inbox")
    defer { app.terminate() }
    let invoice = app.buttons["inbox-invoice"]
    let photos = app.buttons["inbox-photos"]
    XCTAssertTrue(invoice.waitForExistence(timeout: 5))
    app.buttons["Next"].tap()
    XCTAssertTrue(invoice.isSelected)
    photos.swipeLeft(velocity: .fast)
    let archive = app.buttons.matching(
      NSPredicate(format: "label == %@ AND identifier != %@", "Archive", "inbox-archive-selection"))
    let toast = app.buttons["Undo"]
    if !toast.exists {
      XCTAssertTrue(archive.firstMatch.waitForExistence(timeout: 3))
      archive.firstMatch.tap()
    }
    XCTAssertTrue(toast.waitForExistence(timeout: 5))
    XCTAssertFalse(photos.exists)
    toast.tap()
    XCTAssertTrue(photos.waitForExistence(timeout: 5))
    XCTAssertTrue(photos.isSelected)
  }

  func testInlineRenameRejectsInvalidNameAndCommitsValidName() {
    let app = launch("inlineRename")
    defer { app.terminate() }
    let original = app.buttons["Rename Meeting notes.txt"]
    XCTAssertTrue(original.waitForExistence(timeout: 5))
    original.tap()
    let field = app.textFields["File name"]
    XCTAssertTrue(field.waitForExistence(timeout: 5))
    field.typeText("/")
    app.buttons["Save"].tap()
    expectLabel(app.staticTexts["rename-error"], "Enter a valid file name.")
    app.buttons["Cancel"].tap()
    XCTAssertTrue(original.waitForExistence(timeout: 5))
    original.tap()
    XCTAssertTrue(field.waitForExistence(timeout: 5))
    field.typeText(" draft")
    app.buttons["Save"].tap()
    XCTAssertTrue(app.staticTexts["Meeting notes.txt draft"].waitForExistence(timeout: 5))
  }

  func testPermissionGroupPreservesRequiredLeaf() {
    let app = launch("roleAccess")
    defer { app.terminate() }
    let pages = app.buttons["Pages access"]
    XCTAssertTrue(pages.waitForExistence(timeout: 5))
    XCTAssertEqual(pages.value as? String, "Mixed")
    pages.tap()
    XCTAssertEqual(pages.value as? String, "All")
    XCTAssertEqual(app.switches["Publish pages"].value as? String, "1")
    pages.tap()
    XCTAssertEqual(pages.value as? String, "Mixed")
    let required = app.switches["View pages"]
    XCTAssertFalse(required.isEnabled)
    XCTAssertEqual(required.value as? String, "1")
    expectLabel(app.staticTexts["permission-count"], "1 permission granted")
  }

  func testTimerPresetsUpdateNativeWheel() {
    let app = launch("kitchenTimer")
    defer { app.terminate() }
    XCTAssertTrue(app.buttons["Eggs"].waitForExistence(timeout: 5))
    app.buttons["Eggs"].tap()
    expectLabel(app.staticTexts["timer-minutes"], "7 min")
    let wheel = app.pickerWheels.firstMatch
    XCTAssertEqual(wheel.value as? String, "7")
    wheel.adjust(toPickerWheelValue: "8")
    expectLabel(app.staticTexts["timer-minutes"], "8 min")
  }

  func testBrightnessSliderReachesBothEndpoints() {
    let app = launch("brightness")
    defer { app.terminate() }
    let slider = app.sliders["brightness-slider"]
    XCTAssertTrue(slider.waitForExistence(timeout: 5))
    let value = app.staticTexts["brightness-value"]
    expectLabel(value, "0%")
    // Drag the thumb past each end to cover the track and the native drag threshold.
    let minThumb = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5))
    let maxThumb = slider.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5))
    let leftEdge = slider.coordinate(withNormalizedOffset: CGVector(dx: -0.1, dy: 0.5))
    let rightEdge = slider.coordinate(withNormalizedOffset: CGVector(dx: 1.1, dy: 0.5))
    minThumb.press(
      forDuration: 0.1, thenDragTo: rightEdge, withVelocity: .slow, thenHoldForDuration: 0.2)
    expectLabel(value, "100%")
    maxThumb.press(
      forDuration: 0.1, thenDragTo: leftEdge, withVelocity: .slow, thenHoldForDuration: 0.2)
    expectLabel(value, "0%")
  }
}
