//
//  MockEnvironment.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 22/12/2026.
//

import Foundation
import PyanMocking

/// Environment variables carrying mock configurations, for any way of launching the app under test.
///
/// With `XCUIApplication`, use `configure(_:)` instead. Elsewhere, such as on Linux and Windows,
/// pass ``variables`` to the process you launch:
///
/// ```swift
/// var environment = MockEnvironment()
/// environment.set("fetch.duration", value: 2, for: MockIdentifier.someService)
///
/// let process = Process()
/// process.executableURL = appURL
/// process.environment = environment.variables
/// try process.run()
/// ```
public struct MockEnvironment: Sendable {
	/// The environment variables, the ones the environment was created with included.
	public private(set) var variables: [String: String]

	/// Creates an environment that adds mock configurations to `variables`.
	///
	/// - Parameter variables: The variables to start from. Defaults to the ones of the current
	///   process. Pass an empty dictionary to start from scratch.
	public init(_ variables: [String: String] = ProcessInfo.processInfo.environment) {
		self.variables = variables
	}

	/// Sets the value of a key in the configuration of the mock identified by `mockID`.
	///
	/// The rest of the configuration that ``variables`` already holds for this mock is kept.
	/// The last value set for a key wins.
	///
	/// - Parameters:
	///   - key: The configuration key (supports dot-notation scoping, e.g. `"fetch.duration"`).
	///   - value: The value to set. `Date` values are automatically formatted as ISO 8601.
	///     `nil` removes the key, which the app then reads as `nil`.
	///   - mockID: The identifier of the mock to configure.
	public mutating func set(_ key: String, value: Any?, for mockID: some UITestsMockIdentifier) {
		set(key, value: value, environmentKey: mockID.environmentKey)
	}

	internal mutating func set(_ key: String, value: Any?, environmentKey: String) {
		var items = [MockConfigCoding.removing(key, from: variables[environmentKey] ?? "")]
		if let value {
			let valueString = (value as? Date)?.ISO8601Format() ?? "\(value)"
			items.append(MockConfigCoding.encode(key: key, value: valueString))
		}
		let configuration = items.filter { !$0.isEmpty }.joined(separator: ";")
		variables[environmentKey] = configuration.isEmpty ? nil : configuration
	}
}
