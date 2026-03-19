//
//  AsyncMethodResult.swift
//  PyanArchitecture
//
//  Created by Perceval Archimbaud on 17/03/2026.
//

#if DEBUG

import Foundation

/// Wraps a non-throwing async method result with an optional simulated delay.
///
/// Call ``simulate()`` inside your mock implementation to replay the configured outcome
/// after waiting for ``duration`` seconds.
public struct AsyncMethodResult<ReturnType> {
	public let result: ReturnType
	public let duration: TimeInterval

	/// Creates a result that will return `result` after the given `duration`.
	///
	/// - Parameters:
	///   - result: The value to return.
	///   - duration: Simulated delay in seconds.
	public init(_ result: ReturnType, duration: TimeInterval? = nil) {
        self.result = result
        self.duration = duration ?? 0
    }

	/// Waits for ``duration`` then returns the result.
	public func simulate() async -> ReturnType {
		try? await Task.sleep(for: .milliseconds(Int(duration * 1000)))
        return result
    }
}

extension AsyncMethodResult: @unchecked Sendable where ReturnType: Sendable {}

public extension AsyncMethodResult where ReturnType: Sendable {
	/// Callback-based variant of ``simulate()``.
	func simulate(_ completion: (@Sendable (ReturnType) -> Void)?) {
		let result = self.result
		let duration = self.duration
		Task {
			try? await Task.sleep(for: .milliseconds(Int(duration * 1000)))
			completion?(result)
		}
	}
}

public extension AsyncMethodResult where ReturnType == Void {
    /// Convenience initializer for a `Void` result.
    init(duration: TimeInterval? = nil) {
        self.result = ()
        self.duration = duration ?? 0
    }
}

#endif
