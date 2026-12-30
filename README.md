# PyanTesting

Testing utilities and environment-driven mock configuration.

## Features

### Mock Configuration for UI Tests

- Environment-based configuration bridging the UI test and app targets
- Typed accessors for `Bool`, `String`, `Double`, `Int`, and `Date` values
- Dot-notation scoping for per-method configuration
- Simulated latency support on async operations
- Mock result types for async, throwing, and API-call methods
- `MockEnvironment` to configure an app launched without `XCUIApplication`, on Linux and Windows too

### Testing Utilities

- `confirmationWithTimeout` — like Swift Testing's `confirmation()`, but keeps waiting after
  the body returns until exactly the expected number of confirmations is received or a timeout
  elapses. Unlike `confirmation()`, which completes as soon as the body exits, this allows
  confirmations to arrive asynchronously from spawned `Task`s, delegate callbacks, publishers,
  etc. Each confirmation beyond the expected count records an issue, and an expected count of
  `0` checks that no confirmation arrives before the timeout.

## Requirements

### Platform

- iOS 18.0+
- macOS 15.0+
- macCatalyst 18.0+
- tvOS 18.0+
- watchOS 11.0+
- visionOS 2.0+
- Linux and Windows, without the `XCUIApplication` helpers

### Toolchain

- Swift 6.2+

## Installation

### Swift Package Manager

Add PyanTesting to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/percypyan/pyan-testing.git", .upToNextMinor(from: "0.3.1"))
]
```

## Quick Start

### Testing Utilities

```swift
@Test func eventIsDelivered() async {
    await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
        // The body can return before confirm() is called —
        // confirmationWithTimeout keeps waiting.
        Task {
            try? await Task.sleep(for: .milliseconds(50))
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

#### 3. Configure from UI tests

```swift
let app = XCUIApplication()
app.configure(MockIdentifier.someService)
    .set("fetch.duration", value: 2)
    .set("fetch.isFailing", value: true)
app.launch()
```

Without `XCUIApplication`, pass the configuration to the process you launch:

```swift
var environment = MockEnvironment()
environment.set("fetch.isFailing", value: true, for: MockIdentifier.someService)

let process = Process()
process.executableURL = appURL
process.environment = environment.variables
try process.run()
```

> [!IMPORTANT]
> Link `PyanMocking` to your app target, which reads the configuration, and `PyanTesting` to your
> test targets only. Wrap your own mocks in `#if DEBUG`, so that a release never uses them.

## Documentation

For detailed usage and examples, see the [Getting Started](Sources/PyanTesting/PyanTesting.docc/GettingStarted.md) guide.

## License

This repository uses the MIT license.

See [LICENSE](LICENSE.md) file for details.
