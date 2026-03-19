//
//  ConfirmationWithTimeout.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 19/03/2026.
//

#if DEBUG
#if canImport(Testing)

import Foundation
import Testing
import Synchronization

/// Errors that can occur during a ``confirmationWithTimeout(expectedCount:timeout:body:)`` call.
///
/// These errors represent the different failure modes of a timeout-based confirmation:
/// - The confirmation didn't happen in time.
/// - The body threw an error after confirmations already completed.
/// - A confirmation closure was called after the expected count was already reached.
enum ConfirmationWithTimeoutError: LocalizedError {
	/// The expected number of confirmations was not reached before the timeout elapsed.
	///
	/// - Parameters:
	///   - maxDuration: The timeout duration that was exceeded.
	///   - expectedCount: The expected number of confirmations.
	///   - count: The actual number of confirmations received.
	case timeout(maxDuration: Duration, expectedCount: Int, count: Int)

	/// An error was thrown by the body closure after all confirmations had already completed.
	///
	/// - Parameter error: The error that was thrown.
	case unexpectedErrorAfterCompletion(Error)

	/// The confirmation closure was called after the expected count had already been reached.
	case unexpectedConfirmationAfterCompletion

	var errorDescription: String? {
		return switch self {
		case .timeout(let duration, let expectedCount, let count):
			"Confirmation timed out (exceeded \(duration)): expected \(expectedCount) confirmations, but \(count) was made."
		case .unexpectedErrorAfterCompletion(let error):
			"Misusage - Error thrown after confirmations completed: \(error.localizedDescription)"
		case .unexpectedConfirmationAfterCompletion:
			"All confirmations have already been made."
		}
	}
}

internal func _confirmationWithTimeout(
	expectedCount: Int = 1,
	timeout: Duration = .seconds(0.1),
	body: @Sendable @escaping (@Sendable @escaping () -> Void) async throws -> Void
) async throws {
	try await withCheckedThrowingContinuation { continuation in
		let isCompleted = Mutex(false)
		let count = Mutex<Int>(0)
		let task = Task { @Sendable in
			do {
				try await body({
					isCompleted.withLock { isCompleted in
						guard !isCompleted else {
							fatalError(
								ConfirmationWithTimeoutError.unexpectedConfirmationAfterCompletion.localizedDescription
							)
						}
						count.withLock { count in
							count += 1
							if count == expectedCount {
								isCompleted = true
								continuation.resume()
							}
						}
					}
				})
			} catch {
				isCompleted.withLock { isCompleted in
					guard !isCompleted else {
						return count.withLock { count in
							if count == expectedCount {
								fatalError(
									ConfirmationWithTimeoutError
										.unexpectedErrorAfterCompletion(error)
										.localizedDescription
								)
							}
						}
					}
					isCompleted = true
					continuation.resume(throwing: error)
				}
			}
		}
		Task { @Sendable in
			try! await Task.sleep(for: timeout)
			isCompleted.withLock { isCompleted in
				guard !isCompleted else { return }
				task.cancel()
				count.withLock { count in
					isCompleted = true
					if count != expectedCount {
						continuation.resume(throwing: ConfirmationWithTimeoutError.timeout(
							maxDuration: timeout,
							expectedCount: expectedCount,
							count: count
						))
					} else {
						isCompleted = true
						continuation.resume()
					}
				}
			}
		}
	}
}

/// Confirms that an event occurs a given number of times before a timeout elapses (throwing variant).
///
/// Unlike Swift Testing's `confirmation()`, which returns as soon as the body closure
/// returns (meaning confirmations must happen *before* the body finishes),
/// `confirmationWithTimeout` keeps waiting after the body returns until either all
/// expected confirmations have been received or the timeout elapses. This makes it
/// possible to set up observers in the body, return immediately, and let confirmations
/// arrive asynchronously — for example from a `Task`, a delegate callback, or a
/// Combine publisher.
///
/// If the expected number of confirmations hasn't been reached before the timeout
/// expires, a test issue is recorded automatically.
///
/// ```swift
/// try await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
///     // The body can return before `confirm` is called.
///     // confirmationWithTimeout will keep waiting.
///     Task {
///         try await Task.sleep(for: .milliseconds(100))
///         confirm()
///     }
/// }
/// ```
///
/// - Parameters:
///   - expectedCount: The number of times the confirmation closure must be called
///     for the test to pass. Defaults to `1`.
///   - timeout: The maximum duration to wait for all confirmations before
///     recording a test failure. Defaults to `0.1` seconds.
///   - body: A closure that receives a `confirm` callback. Call `confirm()` each
///     time the expected event occurs. The body may return before all confirmations
///     are received. The closure may throw.
///
/// - Throws: Rethrows any error thrown by `body`.
public func confirmationWithTimeout(
	expectedCount: Int = 1,
	timeout: Duration = .seconds(0.1),
	body: @Sendable @escaping (@Sendable @escaping () -> Void) async throws -> Void
) async throws {
	do {
		try await _confirmationWithTimeout(expectedCount: expectedCount, timeout: timeout, body: body)
	} catch {
		if let error = error as? ConfirmationWithTimeoutError {
			Issue.record(error, "\(error.localizedDescription)")
		} else {
			throw error
		}
	}
}

/// Confirms that an event occurs a given number of times before a timeout elapses (non-throwing variant).
///
/// Unlike Swift Testing's `confirmation()`, which returns as soon as the body closure
/// returns (meaning confirmations must happen *before* the body finishes),
/// `confirmationWithTimeout` keeps waiting after the body returns until either all
/// expected confirmations have been received or the timeout elapses. This makes it
/// possible to set up observers in the body, return immediately, and let confirmations
/// arrive asynchronously — for example from a `Task`, a delegate callback, or a
/// Combine publisher.
///
/// If the expected number of confirmations hasn't been reached before the timeout
/// expires, a test issue is recorded automatically.
///
/// ```swift
/// await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
///     // The body can return before `confirm` is called.
///     // confirmationWithTimeout will keep waiting.
///     Task {
///         try await Task.sleep(for: .milliseconds(100))
///         confirm()
///     }
/// }
/// ```
///
/// - Parameters:
///   - expectedCount: The number of times the confirmation closure must be called
///     for the test to pass. Defaults to `1`.
///   - timeout: The maximum duration to wait for all confirmations before
///     recording a test failure. Defaults to `0.1` seconds.
///   - body: A closure that receives a `confirm` callback. Call `confirm()` each
///     time the expected event occurs. The body may return before all confirmations
///     are received.
public func confirmationWithTimeout(
	expectedCount: Int = 1,
	timeout: Duration = .seconds(0.1),
	body: @Sendable @escaping (@Sendable @escaping () -> Void) async -> Void
) async {
	do {
		try await _confirmationWithTimeout(expectedCount: expectedCount, timeout: timeout, body: body)
	} catch {
		if let error = error as? LocalizedError {
			Issue.record(error, "\(error.localizedDescription)")
		} else {
			Issue.record(error)
		}
	}
}

#endif
#endif
