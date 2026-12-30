# Changelog

## 0.3.1

### Changed

- The package is named `pyan-testing`, like its repository, so its Xcode scheme is
  `pyan-testing-Package`. Products and modules keep their names.
- This repository starts at 0.3.1: earlier versions are no longer available from it.

## 0.3.0

Release candidate for 1.0.

### Added

- Linux and Windows support. `XCUIApplication.configure(_:)` stays limited to Apple platforms.
- `MockEnvironment`, which writes mock configurations for an app launched without `XCUIApplication`.
- `MockConfig` is `Sendable`.

### Changed

- `confirmationWithTimeout` waits up to 50 milliseconds by default, instead of 10.
- `PyanMocking` is available in release builds too. Wrap your own mocks in `#if DEBUG` to keep them
  out of a release.
- Setting a mock configuration value to `nil` removes its key, so the app reads `nil`.
- Mock result types get a compiler-checked `Sendable` conformance.

### Fixed

- Mock configuration values can hold `;`, `=` and `\`, and can be empty. An app and its UI tests
  must both use this version for these values to be read back unchanged.
- An optional value is written as the value it holds, instead of `Optional(…)`.
- In a configuration written by hand, `key=` now reads as an empty string instead of `"true"`,
  and `key=a=b` reads as `a=b` instead of being ignored. A backslash escapes `;`, `=` and `\`:
  `key=a\;b` reads as `a;b`.

## 0.2.0

### Changed

- `confirmationWithTimeout` checks an exact count: each confirmation beyond `expectedCount`
  records an issue.

### Added

- `confirmationWithTimeout` accepts an `expectedCount` of `0` to check that an event doesn't occur.

### Fixed

- A possible deadlock in `confirmationWithTimeout`.
