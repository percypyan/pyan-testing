# ``PyanMocking``

Environment-driven mock configuration for UI tests.

## Overview

PyanMocking lets you control mock service behavior — success/failure responses,
return values, and simulated latency — entirely through environment variables set
from `XCUIApplication` in your UI test target.

The mock configuration flows in two steps:

1. **UI test target** — use `UITestsMockConfigurationManager` (from the `PyanTesting` library)
   to write key-value pairs into the launch environment.
2. **App target** — mock services conforming to ``UITestsMock`` read those values back through
   ``MockConfig`` and configure themselves accordingly.

### Features

- Environment-based configuration bridging the UI test and app targets
- Typed accessors for `Bool`, `String`, `Double`, `Int`, and `Date` values
- Dot-notation scoping for per-method configuration
- Simulated latency support on async operations
- Mock results for async, throwing, and API-call methods

### Basic Example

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
```

## Topics

### Essentials

- <doc:GettingStarted>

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
