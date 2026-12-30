//
//  ConfirmationWithTimeout.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 19/03/2026.
//

import Foundation
import Testing
import Synchronization

/// Errors that can occur during a `confirmationWithTimeout` call.
internal enum ConfirmationWithTimeoutError: LocalizedError {
	/// The expected number of confirmations was not reached before the timeout elapsed.
	///
	/// - Parameters:
	///   - maxDuration: The timeout duration that was exceeded.
	///   - expectedCount: The expected number of confirmations.
	///   - count: The actual number of confirmations received.
	case timeout(maxDuration: Duration, expectedCount: Int, count: Int)

	/// The confirmation closure was called after the expected count had already been reached.
	case unexpectedConfirmationAfterCompletion

	var errorDescription: String? {
		return switch self {
		case let .timeout(duration, expectedCount, count):
			if expectedCount != 1 {
				"Confirmation timed out (exceeded \(duration)): expected \(expectedCount) confirmations, but \(count) was made."
			} else {
				"Confirmation timed out (exceeded \(duration))."
			}
		case .unexpectedConfirmationAfterCompletion:
			"Confirmation was called after the expected count was already reached."
		}
	}
}

/// Confirms that an event occurs exactly a given number of times before a timeout elapses.
///
/// Unlike Swift Testing's `confirmation()`, which returns as soon as the body closure
/// returns (meaning confirmations must happen *before* the body finishes),
/// `confirmationWithTimeout` keeps waiting after the body returns until either exactly
/// `expectedCount` confirmations have been received or the timeout elapses. This makes it
/// possible to set up observers in the body, return immediately, and let confirmations
/// arrive asynchronously — for example from a `Task`, a delegate callback, or a
/// Combine publisher.
///
/// The call returns as soon as the count reaches `expectedCount`. If the count hasn't
/// been reached before the timeout expires, a test issue is recorded automatically.
/// Each confirmation beyond `expectedCount` also records a test issue, even one that
/// arrives after the call returned. `withKnownIssue` doesn't match that issue when `confirm`
/// is called outside the test's task, for example from a `DispatchQueue`.
///
/// With an `expectedCount` of `0`, the call waits for the whole timeout and passes if
/// no confirmation arrives.
///
/// ```swift
/// await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
///     // The body can return before `confirm` is called.
///     // confirmationWithTimeout will keep waiting.
///     Task {
///         try? await Task.sleep(for: .milliseconds(100))
///         confirm()
///     }
/// }
/// ```
///
/// - Parameters:
///   - expectedCount: The exact number of times the confirmation closure must be
///     called for the test to pass. Pass `0` to check that the event doesn't occur
///     before the timeout elapses. Defaults to `1`.
///   - timeout: The maximum duration to wait for all confirmations before
///     recording a test failure. With an `expectedCount` of `0`, the call always
///     waits this long. Defaults to `50` milliseconds: pass a longer one for a slower event.
///   - body: A closure that receives a `confirm` callback. Call `confirm()` each
///     time the expected event occurs. The body may return before all confirmations
///     are received. The closure may throw.
///   - sourceLocation: The source location a timeout or extra confirmation issue is
///     attributed to. Defaults to the call site.
///
/// - Throws: An error thrown by `body` before all confirmations are received and
///   before the timeout elapses.
public func confirmationWithTimeout(
	expectedCount: Int = 1,
	timeout: Duration = .milliseconds(50),
	body: @Sendable @escaping (@Sendable @escaping () -> Void) async throws -> Void,
	sourceLocation: SourceLocation = #_sourceLocation
) async throws {
	do {
		try await _confirmationWithTimeout(
			expectedCount: expectedCount,
			timeout: timeout,
			body: body,
			sourceLocation: sourceLocation
		)
	} catch {
		if let error = error as? ConfirmationWithTimeoutError {
			Issue.record("\(error.localizedDescription)", sourceLocation: sourceLocation)
		} else {
			throw error
		}
	}
}

/// Non-throwing variant of ``confirmationWithTimeout(expectedCount:timeout:body:sourceLocation:)-89i82``.
public func confirmationWithTimeout(
	expectedCount: Int = 1,
	timeout: Duration = .milliseconds(50),
	body: @Sendable @escaping (@Sendable @escaping () -> Void) async -> Void,
	sourceLocation: SourceLocation = #_sourceLocation
) async {
	do {
		try await _confirmationWithTimeout(
			expectedCount: expectedCount,
			timeout: timeout,
			body: body,
			sourceLocation: sourceLocation
		)
	} catch {
		if let error = error as? ConfirmationWithTimeoutError {
			Issue.record("\(error.localizedDescription)", sourceLocation: sourceLocation)
		} else if let error = error as? LocalizedError {
			Issue.record(error, "\(error.localizedDescription)", sourceLocation: sourceLocation)
		} else {
			Issue.record(error, sourceLocation: sourceLocation)
		}
	}
}

/// The progress of one `confirmationWithTimeout` call.
private struct ConfirmationState {
	var count = 0
	/// Taken out by whichever event decides the outcome, so the call resumes exactly once.
	var continuation: CheckedContinuation<Void, any Error>?
}

/// Lets several closures share the state: Swift 6.2 refuses it for a `Mutex` held in a local variable.
private final class SharedConfirmationState: Sendable {
	private let state = Mutex(ConfirmationState())

	func withLock<Result: Sendable>(_ body: (inout ConfirmationState) -> Result) -> Result {
		state.withLock { body(&$0) }
	}
}

internal func _confirmationWithTimeout(
	expectedCount: Int,
	timeout: Duration,
	body: @Sendable @escaping (@Sendable @escaping () -> Void) async throws -> Void,
	sourceLocation: SourceLocation = #_sourceLocation
) async throws {
	let state = SharedConfirmationState()

	// The body runs in an unstructured task so the call can return before the body does.
	try await withCheckedThrowingContinuation { continuation in
		state.withLock { $0.continuation = continuation }

		let confirm: @Sendable () -> Void = {
			let (count, completion) = state.withLock { state in
				state.count += 1
				return (state.count, state.count == expectedCount ? state.continuation.take() : nil)
			}
			if count > expectedCount {
				Issue.record(
					"\(ConfirmationWithTimeoutError.unexpectedConfirmationAfterCompletion.localizedDescription)",
					sourceLocation: sourceLocation
				)
			}
			completion?.resume()
		}

		Task {
			do {
				try await withThrowingTaskGroup { group in
					group.addTask {
						try await body(confirm)
					}
					group.addTask {
						try await Task.sleep(for: timeout)
						let (count, pending) = state.withLock { ($0.count, $0.continuation.take()) }
						if count < expectedCount {
							pending?.resume(throwing: ConfirmationWithTimeoutError.timeout(
								maxDuration: timeout,
								expectedCount: expectedCount,
								count: count
							))
						} else {
							pending?.resume()
						}
					}

					// The body may return before the outcome is decided: the timeout then decides it.
					try await group.next()
					if state.withLock({ $0.continuation == nil }) {
						group.cancelAll()
					} else {
						try await group.next()
					}
				}
			} catch {
				state.withLock { $0.continuation.take() }?.resume(throwing: error)
			}
		}
	}
}
