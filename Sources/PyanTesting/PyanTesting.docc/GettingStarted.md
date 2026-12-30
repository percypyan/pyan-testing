# Getting Started

How to use UI test configuration helpers and testing utilities with PyanTesting.

## Overview

PyanTesting provides ``UITestsMockConfigurationManager`` for setting up mock configuration
from UI tests, and general-purpose testing utilities like
``confirmationWithTimeout(expectedCount:timeout:body:sourceLocation:)-89i82``.

> Tip: For defining mock services and reading configuration values in your app target,
> see the `PyanMocking` library.

## Configure Mocks from UI Tests

In your UI test target, use `XCUIApplication.configure(_:)` to set key-value pairs
in the launch environment before calling `launch()`.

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

### Launch the App without XCUIApplication

`XCUIApplication` only exists on Apple platforms. Elsewhere, such as on Linux and Windows, build
the environment with ``MockEnvironment`` and pass it to the process you launch:

```swift
var environment = MockEnvironment()
environment.set("fetch.isFailing", value: true, for: MockIdentifier.someService)

let process = Process()
process.executableURL = appURL
process.environment = environment.variables
try process.run()
```

### Key Scoping

Keys use dot-notation to scope values to a specific method. For example,
`"fetch.duration"` sets the `duration` key inside the `fetch` scope.

A `duration` key set at the root level is used as fallback when no scoped duration is found.

## Testing Utilities

### Confirmation with Timeout

Swift Testing's `confirmation()` returns as soon as its body closure returns. This means every
confirmation must happen *before* the body finishes — spawning a `Task` inside the body and
returning won't work, because `confirmation` completes immediately when the body exits.

``confirmationWithTimeout(expectedCount:timeout:body:sourceLocation:)-89i82`` removes this limitation. It continues
waiting after the body returns until either exactly `expectedCount` confirmations are received
or the timeout elapses. This makes it safe to set up asynchronous observers in the body, return
immediately, and let confirmations arrive later — from a `Task`, a delegate callback, a
Combine publisher, etc.

If the expected confirmations aren't received before the timeout, the test fails with a clear
diagnostic instead of hanging.

```swift
@Test func publisherEmitsValue() async {
    await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
        // The body returns right away, but confirmationWithTimeout
        // keeps waiting until confirm() is called or the timeout hits.
        Task {
            try? await Task.sleep(for: .milliseconds(50))
            confirm()
        }
    }
}
```

You can also expect multiple confirmations:

```swift
@Test func batchNotifications() async {
    await confirmationWithTimeout(expectedCount: 3, timeout: .seconds(2)) { confirm in
        notificationCenter.observe(.itemAdded) { _ in confirm() }
        await store.addItems(["a", "b", "c"])
    }
}
```

The count is exact: the call returns as soon as it reaches `expectedCount`, and each
confirmation beyond it records a test issue, even one that arrives after the call returned.

To check that an event doesn't occur, pass an `expectedCount` of `0`. The call then waits for
the whole timeout and passes if no confirmation arrives:

```swift
@Test func emptyBatchSendsNoNotification() async {
    await confirmationWithTimeout(expectedCount: 0, timeout: .milliseconds(50)) { confirm in
        notificationCenter.observe(.itemAdded) { _ in confirm() }
        await store.addItems([])
    }
}
```

When the body throws, the throwing overload is used instead: call it with `try await`.
