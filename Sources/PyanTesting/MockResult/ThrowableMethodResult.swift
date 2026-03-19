//
//  ThrowableMethodResult.swift
//  PyanArchitecture
//
//  Created by Perceval Archimbaud on 17/03/2026.
//

#if DEBUG

import Foundation

/// Wraps a synchronous throwing method result.
///
/// Call ``simulate()`` inside your mock implementation to replay the configured outcome.
public enum ThrowableMethodResult<ReturnType> {
	/// A success that returns the given value.
	case success(ReturnType)
	/// A failure that throws the given `Error`.
    case failure(Error)

	/// Replays the result: returns the value on success, throws the error on failure.
	public func simulate() throws -> ReturnType {
        switch self {
        case .failure(let error): throw error
        case .success(let result): return result
        }
    }
}

extension ThrowableMethodResult: @unchecked Sendable where ReturnType: Sendable {}

public extension ThrowableMethodResult where ReturnType == Void {
    /// Convenience for a `Void` success result.
    static var success: ThrowableMethodResult<ReturnType> {
        return .success(())
    }
}

#endif
