//
//  UITestMockConfigurationManager.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 03/12/2025.
//

#if canImport(XCTest)

import XCTest

/// Builds a mock configuration string and injects it into an `XCUIApplication`'s launch environment.
///
/// Use the chainable ``set(_:value:)`` method to append key-value pairs before launching the app.
@MainActor
public struct UITestsMockConfigurationManager {
    private let app: XCUIApplication
    private let configurationEnvironmentKey: String

    internal init(app: XCUIApplication, configurationEnvironmentKey: String) {
        self.app = app
        self.configurationEnvironmentKey = configurationEnvironmentKey
    }

    /// Appends a key-value pair to the mock configuration.
    ///
    /// - Parameters:
    ///   - key: The configuration key (supports dot-notation scoping, e.g. `"fetch.duration"`).
    ///   - value: The value to set. `Date` values are automatically formatted as ISO 8601.
    /// - Returns: `self` for chaining.
    @discardableResult
    public func set(_ key: String, value: Any) -> Self {
        let current = app.launchEnvironment[configurationEnvironmentKey] ?? ""
        let separator = current.isEmpty ? "" : ";"
        let valueString: String
        if let date = value as? Date {
            valueString = date.ISO8601Format()
        } else {
            valueString = "\(value)"
        }
        app.launchEnvironment[configurationEnvironmentKey] = "\(current)\(separator)\(key)=\(valueString)"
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
