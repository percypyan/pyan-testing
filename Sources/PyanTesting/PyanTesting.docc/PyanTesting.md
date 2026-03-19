# ``PyanTesting``

Testing utilities and environment-driven mock configuration.

## Overview

PyanTesting provides two complementary sets of tools:

1. **Mock configuration for UI tests** — control mock service behavior (success/failure responses,
   return values, simulated latency) entirely through environment variables set from
   `XCUIApplication` in your UI test target.
2. **General-purpose testing utilities** — helpers such as ``confirmationWithTimeout(expectedCount:timeout:body:)``
   that extend what the Swift Testing framework offers out of the box.

### Mock Configuration

The mock configuration flows in two steps:

1. **UI test target** — use ``UITestsMockConfigurationManager`` (via `XCUIApplication.configure(_:)`)
   to write key-value pairs into the launch environment.
2. **App target** — mock services conforming to ``UITestsMock`` read those values back through
   ``MockConfig`` and configure themselves accordingly.

#### Features

- Environment-based configuration bridging the UI test and app targets
- Typed accessors for `Bool`, `String`, `Double`, `Int`, and `Date` values
- Dot-notation scoping for per-method configuration
- Simulated latency support on async operations
- Result builders for async, throwing, and API-call mock results

#### Basic Example

```swift
// In your UI test
let app = XCUIApplication()
app.configure(MockIdentifier.someService)
    .set("fetch.duration", value: 2)
    .set("fetch.isFailing", value: true)
app.launch()

// In your app (DEBUG only)
final class MockSomeService: SomeService, UITestsMock {
    static let id: MockIdentifier = .someService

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
}
```

### Testing Utilities

Swift Testing's `confirmation()` returns as soon as its body closure returns, so every
confirmation must happen *before* the body finishes. If the event is delivered asynchronously
(e.g. from a `Task`, a delegate callback, or a publisher), there is no way to wait for it.

``confirmationWithTimeout(expectedCount:timeout:body:)`` solves this by continuing to wait
after the body returns, until either all expected confirmations are received or the timeout
elapses. If the timeout is reached first, a test issue is recorded automatically.

```swift
try await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
    // The body can return before `confirm` is called —
    // confirmationWithTimeout keeps waiting.
    Task {
        try await Task.sleep(for: .milliseconds(100))
        confirm()
    }
}
```

## Topics

### Essentials

- <doc:GettingStarted>

### Testing Utilities

- ``confirmationWithTimeout(expectedCount:timeout:body:)``
- ``confirmationWithTimeout(expectedCount:timeout:body:)``

### Defining Mocks

- ``UITestsMockIdentifier``
- ``UITestsMock``

### Mocking Methods

- ``APICallMock``
- ``AsyncMethodResult``
- ``AsyncThrowableMethodResult``
- ``ThrowableMethodResult``

### Reading Configuration

- ``MockConfig``

### Configuring from UI Tests

- ``UITestsMockConfigurationManager``
