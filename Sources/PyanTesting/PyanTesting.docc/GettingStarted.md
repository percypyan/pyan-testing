# Getting Started

How to set up environment-driven mocks and use testing utilities with PyanTesting.

## Overview

PyanTesting provides environment-driven mock configuration that bridges your UI test target
and your app target through environment variables, as well as general-purpose testing utilities
like ``confirmationWithTimeout(expectedCount:timeout:body:)-3qasx``.

## Define Mock Identifiers

Create a `String`-backed enum conforming to ``UITestsMockIdentifier``.
This enum is compiled by **both** the app and the UI test target so that both sides
share the same keys.

```swift
#if DEBUG
enum MockIdentifier: String, UITestsMockIdentifier {
    case someService
    case anotherService
}
#endif
```

Each case automatically maps to an environment variable named `MOCK_<RAWVALUE>_CONFIG`
(e.g. `MOCK_SOMESERVICE_CONFIG`).

## Create a Mock Service

Conform your mock to ``UITestsMock`` and implement ``UITestsMock/fromEnvironment()``.
Use the ``MockConfig`` accessors to read typed values and the result builders to produce
pre-configured return values.

```swift
#if DEBUG
final class MockSomeService: SomeService, UITestsMock {
    static let id: MockIdentifier = .someService

    let fetchResult: AsyncThrowableMethodResult<String>

    init(fetchResult: AsyncThrowableMethodResult<String>) {
        self.fetchResult = fetchResult
    }

    static func fromEnvironment() -> Self {
        let config = environmentConfig()
        let fetchResult = config.asyncThrowableMethod(identifier: "fetch") { c in
            if c.bool(for: "isFailing") == true {
                throw URLError(.badServerResponse)
            }
            return c.string(for: "result") ?? "default"
        }
        return .init(fetchResult: fetchResult)
    }

    func fetchSomething() async throws -> String {
        return try await fetchResult.simulate()
    }
}
#endif
```

### Choosing a Result Builder

``MockConfig`` provides several result builders depending on the method signature you need to mock:

| Builder | Use when the method is... |
|---|---|
| `asyncThrowableMethod` | `async throws` |
| `asyncMethod` | `async` (non-throwing) |
| `throwableMethod` | `throws` (synchronous) |
| `apiCall` | `async throws` returning API response data |
| `scoped` | you just need a scoped config without a result wrapper |

All async builders support a `duration` key to simulate latency. By default, all durations are set to 0 seconds, to
ensure that tests run swiftly.

## Configure from UI Tests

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

### Key Scoping

Keys use dot-notation to scope values to a specific method. For example,
`"fetch.duration"` sets the `duration` key inside the `fetch` scope.
The ``MockConfig`` result builders handle scoping automatically when you pass
the `identifier` parameter.

A `duration` key set at the root level is used as fallback when no scoped duration is found.

## Testing Utilities

### Confirmation with Timeout

Swift Testing's `confirmation()` returns as soon as its body closure returns. This means every
confirmation must happen *before* the body finishes — spawning a `Task` inside the body and
returning won't work, because `confirmation` completes immediately when the body exits.

``confirmationWithTimeout(expectedCount:timeout:body:)`` removes this limitation. It continues
waiting after the body returns until either all expected confirmations are received or the
timeout elapses. This makes it safe to set up asynchronous observers in the body, return
immediately, and let confirmations arrive later — from a `Task`, a delegate callback, a
Combine publisher, etc.

If the expected confirmations aren't received before the timeout, the test fails with a clear
diagnostic instead of hanging.

```swift
@Test func publisherEmitsValue() async throws {
    try await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
        // The body returns right away, but confirmationWithTimeout
        // keeps waiting until confirm() is called or the timeout hits.
        Task {
            try await Task.sleep(for: .milliseconds(50))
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

A non-throwing overload is available when the body cannot throw, so you can use `await` instead
of `try await`.
