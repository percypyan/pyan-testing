# Getting Started

How to set up environment-driven mocks with PyanMocking.

## Overview

PyanMocking provides environment-driven mock configuration that bridges your UI test target
and your app target through environment variables.

> Important: Link PyanMocking to your app target, which reads the configuration. Wrap your own mocks
> in `#if DEBUG`, so that a release never uses them.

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
Use the ``MockConfig`` accessors to read typed values and its mock result methods to produce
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

### Choosing a Mock Result

``MockConfig`` provides several methods to build mock results, depending on the method signature you need to mock:

| Method | Use when the method is... |
|---|---|
| `asyncThrowableMethod` | `async throws` |
| `asyncMethod` | `async` (non-throwing) |
| `throwableMethod` | `throws` (synchronous) |
| `apiCall` | `async throws` returning API response data |
| `scoped` | you just need a scoped config without a result wrapper |

All async variants support a `duration` key to simulate latency. By default, all durations are set to 0 seconds, to
ensure that tests run swiftly.

## Configure from UI Tests

In your UI test target, use `XCUIApplication.configure(_:)` (from the `PyanTesting` library)
to set key-value pairs in the launch environment before calling `launch()`.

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
The ``MockConfig`` methods handle scoping automatically when you pass
the `identifier` parameter.

A `duration` key set at the root level is used as fallback when no scoped duration is found.
