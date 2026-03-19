# PyanTesting

Testing utilities and environment-driven mock configuration.

## Features

### Mock Configuration for UI Tests

- Environment-based configuration bridging the UI test and app targets
- Typed accessors for `Bool`, `String`, `Double`, `Int`, and `Date` values
- Dot-notation scoping for per-method configuration
- Simulated latency support on async operations
- Result builders for async, throwing, and API-call mock results

### Testing Utilities

- `confirmationWithTimeout` — like Swift Testing's `confirmation()`, but keeps waiting after
  the body returns until all expected confirmations are received or a timeout elapses. Unlike
  `confirmation()`, which completes as soon as the body exits, this allows confirmations to
  arrive asynchronously from spawned `Task`s, delegate callbacks, publishers, etc.

## Requirements

### Platform

- iOS 16.0+
- macOS 13.0+
- tvOS 16.0+
- watchOS 9.0+
- visionOS 1.0+

### Toolchain

- Swift 6.2+

## Installation

### Swift Package Manager

Add PyanTesting to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/percypyan/pyan-testing.git", .upToNextMajor("0.1.0"))
]
```

## Quick Start

### Testing Utilities

```swift
@Test func eventIsDelivered() async throws {
    try await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
        // The body can return before confirm() is called —
        // confirmationWithTimeout keeps waiting.
        Task {
            try await Task.sleep(for: .milliseconds(50))
            confirm()
        }
    }
}
```

### Mock Configuration

#### 1. Define mock identifiers (shared between targets)

```swift
#if DEBUG
enum MockIdentifier: String, UITestsMockIdentifier {
    case someService
}
#endif
```

#### 2. Create a mock service (app target)

```swift
#if DEBUG
final class MockSomeService: SomeService, UITestsMock {
    static let id: MockIdentifier = .someService

    let fetchResult: AsyncThrowableMethodResult<String>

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

#### 3. Configure from UI tests

```swift
let app = XCUIApplication()
app.configure(MockIdentifier.someService)
    .set("fetch.duration", value: 2)
    .set("fetch.isFailing", value: true)
app.launch()
```

## Documentation

For detailed usage and examples, see the [Getting Started](Sources/PyanTesting/PyanTesting.docc/GettingStarted.md) guide.

## AI disclaimer

The code of this package is **entirely human-written**.
However, AI has been used to _generate unit tests suites and documentation_. Every generated bit of code or
documentation has been **reviewed and approved by a human developer**.

## License

The repository use an MIT licence.

See [LICENSE](LICENSE.md) file for details.
