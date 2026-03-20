//
//  AsyncThrowableMethodResult.swift
//  PyanArchitecture
//
//  Created by Perceval Archimbaud on 17/03/2026.
//

#if DEBUG

import Foundation

/// Wraps a throwing async method result with an optional simulated delay.
///
/// Combines ``ThrowableMethodResult`` with a delay to mock `async throws` methods.
/// Call ``simulate()`` inside your mock implementation to replay the configured outcome.
public struct AsyncThrowableMethodResult<ReturnType> {
	public let result: ThrowableMethodResult<ReturnType>
	public let duration: TimeInterval

	/// Creates a result from a ``ThrowableMethodResult`` and an optional delay.
	///
	/// - Parameters:
	///   - result: The underlying success or failure result.
	///   - duration: Simulated delay in seconds.
	public init(result: ThrowableMethodResult<ReturnType>, duration: TimeInterval? = nil) {
        self.result = result
        self.duration = duration ?? 0
    }

	/// Waits for ``duration`` then returns the value or throws the error.
	public func simulate() async throws -> ReturnType {
		try await Task.sleep(for: .milliseconds(Int(duration * 1000)))
        return try result.simulate()
    }
}

extension AsyncThrowableMethodResult: @unchecked Sendable where ReturnType: Sendable {}

public extension AsyncThrowableMethodResult where ReturnType: Sendable {
	/// Callback-based variant of ``simulate()``.
	func simulate(_ completion: (@Sendable (Result<ReturnType, Error>) -> Void)?) {
		let result = self.result
		let duration = self.duration
		Task {
			do {
				try? await Task.sleep(for: .milliseconds(Int(duration * 1000)))
				completion?(.success(try result.simulate()))
			} catch {
				completion?(.failure(error))
			}
		}
	}
}

public extension AsyncThrowableMethodResult {
    /// Creates a successful result that will return `data` after the given delay.
    static func success(_ data: ReturnType, duration: TimeInterval? = nil) -> AsyncThrowableMethodResult<ReturnType> {
        return .init(result: .success(data), duration: duration)
    }

    /// Creates a failing result that will throw `error` after the given delay.
    static func failure(_ error: Error, duration: TimeInterval? = nil) -> AsyncThrowableMethodResult<ReturnType> {
        return .init(result: .failure(error), duration: duration)
    }
}

public extension AsyncThrowableMethodResult where ReturnType == Void {
    /// Convenience for a `Void` success result.
    static func success(duration: TimeInterval? = nil) -> AsyncThrowableMethodResult<ReturnType> {
        return .success((), duration: duration)
    }
}

#endif
