//
//  MockConfig.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 05/08/2025.
//

#if DEBUG

import Foundation

/// A parsed key-value configuration read from the process environment.
///
/// Values are set from the UI test side via ``UITestsMockConfigurationManager`` and read
/// in the app target with the typed accessors (``bool(for:)``, ``string(for:)``,
/// ``double(for:)``, ``int(for:)``, ``date(for:)``).
///
/// Keys support dot-notation scoping so that each method in a mock can have its
/// own namespace (e.g. `"fetch.duration"`, `"fetch.isFailing"`).
public struct MockConfig {
    private let config: [String: String]
    private let prefix: String

	internal init(
		for id: UITestsMockIdentifier,
		in environment: [String: String] = ProcessInfo.processInfo.environment
	) {
        var config: [String: String] = [:]
        let items = (environment[id.environmentKey] ?? "").split(separator: ";")
        for item in items {
            let parts = item.split(separator: "=")
            guard
                parts.count >= 1 && parts.count <= 2,
                let key = parts.first
            else { continue }
            let value = parts.count == 2 ? parts.last! : "true"
            config[String(key)] = String(value)
        }

        self.config = config
        self.prefix = ""
    }

    private init(_ config: [String: String] = [:], prefix: String? = nil) {
        self.prefix = prefix == nil || prefix!.isEmpty ? "" : "\(prefix!)."
        self.config = config
    }

    private func value(for key: String) -> String? {
        return config["\(prefix)\(key)"]
    }

	/// Returns a boolean for `key`, interpreting `"on"`, `"true"`, and `"yes"` (case-insensitive) as `true`.
	public func bool(for key: String) -> Bool? {
        guard let value = value(for: key) else { return nil }
        return ["on", "true", "yes"].contains(value.lowercased())
    }

	/// Returns the raw string value for `key`, or `nil` if the key is absent.
	public func string(for key: String) -> String? {
        return value(for: key)
    }

	/// Returns a `Double` parsed from the value for `key`, or `nil` if absent or not a number.
	public func double(for key: String) -> Double? {
        guard let value = value(for: key), let doubleValue = Double(value) else { return nil }
        return doubleValue
    }

	/// Returns an `Int` parsed from the value for `key`, or `nil` if absent or not an integer.
	public func int(for key: String) -> Int? {
        guard let value = value(for: key), let intValue = Int(value) else { return nil }
        return intValue
    }

	/// Returns a `Date` parsed from an ISO 8601 string for `key`, or `nil` if absent or invalid.
	public func date(for key: String) -> Date? {
        guard let value = value(for: key) else { return nil }
        return try? Date(value, strategy: .iso8601)
    }
}

public extension MockConfig {
    typealias APIResponseParserCallback<ResponseType> = (MockConfig) throws -> ResponseType

    /// Builds an ``APICallMock`` from the configuration, scoped to `identifier`.
    ///
    /// The `duration` key is read from the scoped config (or the root config as fallback)
    /// to simulate network latency.
    /// - Parameters:
    ///   - identifier: Optional prefix to scope configuration keys.
    ///   - responseParser: Closure that receives the scoped config and returns or throws the response.
    func apiCall<ResponseType>(
        identifier: String? = nil,
        responseParser: APIResponseParserCallback<ResponseType>
    ) -> APICallMock<ResponseType> {
        let callConfig = MockConfig(config, prefix: identifier)
        let duration = callConfig.double(for: "duration") ?? self.double(for: "duration")

        do {
            let response = try responseParser(callConfig)
            return .success(response, duration: duration)
        } catch {
            return .failure(error, duration: duration)
        }
    }
}

public extension MockConfig {
    typealias ThrowableResultParserCallback<ResponseType> = (MockConfig) throws -> ResponseType
    typealias ResultParserCallback<ResponseType> = (MockConfig) -> ResponseType

    /// Builds an ``AsyncThrowableMethodResult`` that simulates an async throwing method.
    ///
    /// - Parameters:
    ///   - identifier: Optional prefix to scope configuration keys.
    ///   - responseParser: Closure that receives the scoped config and returns or throws the response.
    func asyncThrowableMethod<ResponseType>(
        identifier: String? = nil,
        responseParser: ThrowableResultParserCallback<ResponseType>
    ) -> AsyncThrowableMethodResult<ResponseType> {
        let callConfig = MockConfig(config, prefix: identifier)
        let duration = callConfig.double(for: "duration") ?? self.double(for: "duration")

        do {
            let response = try responseParser(callConfig)
            return .success(response, duration: duration)
        } catch {
            return .failure(error, duration: duration)
        }
    }

    /// Builds an ``AsyncMethodResult`` that simulates an async non-throwing method.
    ///
    /// - Parameters:
    ///   - identifier: Optional prefix to scope configuration keys.
    ///   - responseParser: Closure that receives the scoped config and returns the response.
    func asyncMethod<ResponseType>(
        identifier: String? = nil,
        responseParser: ResultParserCallback<ResponseType>
    ) -> AsyncMethodResult<ResponseType> {
        let callConfig = MockConfig(config, prefix: identifier)
        let duration = callConfig.double(for: "duration") ?? self.double(for: "duration")
        return .init(responseParser(callConfig), duration: duration)
    }

    /// Builds a ``ThrowableMethodResult`` that simulates a synchronous throwing method.
    ///
    /// - Parameters:
    ///   - identifier: Optional prefix to scope configuration keys.
    ///   - responseParser: Closure that receives the scoped config and returns or throws the response.
    func throwableMethod<ResponseType>(
        identifier: String? = nil,
        responseParser: ThrowableResultParserCallback<ResponseType>
    ) -> ThrowableMethodResult<ResponseType> {
        let callConfig = MockConfig(config, prefix: identifier)
        do {
            let response = try responseParser(callConfig)
            return .success(response)
        } catch {
            return .failure(error)
        }
    }

    /// Runs `valueParser` with a config scoped to `identifier`, useful for parsing nested values.
    ///
    /// - Parameters:
    ///   - identifier: Prefix to scope configuration keys.
    ///   - valueParser: Closure that receives the scoped config and returns a value.
    func scoped<Value>(
        identifier: String,
        valueParser: ResultParserCallback<Value>
    ) -> Value {
        let callConfig = MockConfig(config, prefix: identifier)
        return valueParser(callConfig)
    }
}

#endif
