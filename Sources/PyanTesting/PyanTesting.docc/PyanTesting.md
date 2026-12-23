# ``PyanTesting``

Testing utilities and UI test mock configuration helpers.

## Overview

PyanTesting provides two complementary sets of tools:

1. **UI test configuration** — ``UITestsMockConfigurationManager`` lets you set mock configuration
   values on an `XCUIApplication`'s launch environment before launching the app. The mock services
   themselves live in the `PyanMocking` library.
2. **General-purpose testing utilities** — helpers such as ``confirmationWithTimeout(expectedCount:timeout:body:sourceLocation:)-89i82``
   that extend what the Swift Testing framework offers out of the box.

### UI Test Configuration

Use `XCUIApplication.configure(_:)` to write key-value pairs into the launch environment
before calling `launch()`. The app-side mock services (from `PyanMocking`) read those values
back through `MockConfig`.

```swift
@MainActor
func testSomeScreen() {
    let app = XCUIApplication()

    app.configure(MockIdentifier.someService)
        .set("fetch.duration", value: 2)
        .set("fetch.isFailing", value: true)

    app.launch()
    // assert on UI state...
}
```

### Testing Utilities

Swift Testing's `confirmation()` returns as soon as its body closure returns, so every
confirmation must happen *before* the body finishes. If the event is delivered asynchronously
(e.g. from a `Task`, a delegate callback, or a publisher), there is no way to wait for it.

``confirmationWithTimeout(expectedCount:timeout:body:sourceLocation:)-89i82`` solves this by continuing to wait
after the body returns, until either exactly `expectedCount` confirmations are received or the
timeout elapses. If the timeout is reached first, or a confirmation arrives beyond that count, a
test issue is recorded automatically. With an `expectedCount` of `0`, it waits for the whole
timeout and passes if no confirmation arrives.

```swift
await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
    // The body can return before `confirm` is called —
    // confirmationWithTimeout keeps waiting.
    Task {
        try? await Task.sleep(for: .milliseconds(100))
        confirm()
    }
}
```

## Topics

### Essentials

- <doc:GettingStarted>

### Testing Utilities

- ``confirmationWithTimeout(expectedCount:timeout:body:sourceLocation:)-89i82``
- ``confirmationWithTimeout(expectedCount:timeout:body:sourceLocation:)-96rx8``

### Configuring from UI Tests

- ``UITestsMockConfigurationManager``
- ``MockEnvironment``
