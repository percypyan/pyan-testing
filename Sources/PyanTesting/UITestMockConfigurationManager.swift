//
//  UITestMockConfigurationManager.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 03/12/2025.
//

#if canImport(XCUIAutomation)

import XCTest
import PyanMocking

/// Builds a mock configuration string and injects it into an `XCUIApplication`'s launch environment.
///
/// Use the chainable ``set(_:value:)`` method to set values before launching the app.
@MainActor
public struct UITestsMockConfigurationManager {
    private let app: XCUIApplication
    private let configurationEnvironmentKey: String

    internal init(app: XCUIApplication, configurationEnvironmentKey: String) {
        self.app = app
        self.configurationEnvironmentKey = configurationEnvironmentKey
    }

    /// Sets the value of a key in the mock configuration. The last value set for a key wins.
    ///
    /// - Parameters:
    ///   - key: The configuration key (supports dot-notation scoping, e.g. `"fetch.duration"`).
    ///   - value: The value to set. `Date` values are automatically formatted as ISO 8601.
    ///     `nil` removes the key, which the app then reads as `nil`.
    /// - Returns: `self` for chaining.
    @discardableResult
    public func set(_ key: String, value: Any?) -> Self {
        var environment = MockEnvironment(app.launchEnvironment)
        environment.set(key, value: value, environmentKey: configurationEnvironmentKey)
        app.launchEnvironment = environment.variables
        return self
    }
}

public extension XCUIApplication {
	/// Returns a ``UITestsMockConfigurationManager`` for the given mock identifier,
	/// allowing you to set configuration values before launching the app.
	func configure<MockID: UITestsMockIdentifier>(_ mockID: MockID) -> UITestsMockConfigurationManager {
        return UITestsMockConfigurationManager(
            app: self,
			configurationEnvironmentKey: mockID.environmentKey
        )
    }
}

#endif
