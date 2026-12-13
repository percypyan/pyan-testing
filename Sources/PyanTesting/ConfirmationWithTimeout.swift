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

/// Confirms that an event occurs a given number of times before a timeout elapses.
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
///         try? await Task.sleep(for: .milliseconds(100))
///         confirm()
///     }
/// }
/// ```
///
/// - Parameters:
///   - expectedCount: The number of times the confirmation closure must be called
///     for the test to pass. Defaults to `1`.
///   - timeout: The maximum duration to wait for all confirmations before
///     recording a test failure. Defaults to `10` milliseconds.
///   - body: A closure that receives a `confirm` callback. Call `confirm()` each
///     time the expected event occurs. The body may return before all confirmations
///     are received. The closure may throw.
///   - sourceLocation: The source location a timeout issue is attributed to.
///     Defaults to the call site.
///
/// - Throws: An error thrown by `body` before all confirmations are received and
///   before the timeout elapses.
public func confirmationWithTimeout(
	expectedCount: Int = 1,
	timeout: Duration = .milliseconds(10),
	body: @Sendable @escaping (@Sendable @escaping () -> Void) async throws -> Void,
	sourceLocation: SourceLocation = #_sourceLocation
) async throws {
	do {
		try await _confirmationWithTimeout(expectedCount: expectedCount, timeout: timeout, body: body)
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
	timeout: Duration = .milliseconds(10),
	body: @Sendable @escaping (@Sendable @escaping () -> Void) async -> Void,
	sourceLocation: SourceLocation = #_sourceLocation
) async {
	do {
		try await _confirmationWithTimeout(expectedCount: expectedCount, timeout: timeout, body: body)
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

internal func _confirmationWithTimeout(
	expectedCount: Int,
	timeout: Duration,
	body: @Sendable @escaping (@Sendable @escaping () -> Void) async throws -> Void,
	sourceLocation: SourceLocation = #_sourceLocation
) async throws {
	let confirmationCount = Mutex<Int>(0)
	let isContinued = Mutex<Bool>(false)

	// Continue either when all confirmation has occurred, or when cancellation has been published.
	try await withCheckedThrowingContinuation { continuation in
		Task { @Sendable in
			do {
				try await withThrowingTaskGroup { group in
					group.addTask { @Sendable in
						try await body {
							confirmationCount.withLock { confirmationCount in
								confirmationCount += 1
								if confirmationCount == expectedCount {
									isContinued.withLock { isContinued in
										if !isContinued {
											continuation.resume()
											isContinued = true
										}
									}
								}
							}
						}
						try Task.checkCancellation()
					}
					group.addTask { @Sendable in
						try await Task.sleep(for: timeout)
						isContinued.withLock { isContinued in
							if !isContinued {
								continuation.resume(throwing: ConfirmationWithTimeoutError.timeout(
									maxDuration: timeout,
									expectedCount: expectedCount,
									count: confirmationCount.withLock { $0 }
								))
								isContinued = true
							}
						}
					}

					// Rethrow body or if cancelled
					try await group.next() // First task to complete, might be body that did not wait for confirmation.
					if isContinued.withLock({ $0 == true }) {
						group.cancelAll()
					} else {
						try await group.next() // Wait for timeout (only throw if cancelled)
					}
				}
			} catch {
				isContinued.withLock { isContinued in
					if !isContinued {
						continuation.resume(throwing: error)
						isContinued = true
					}
				}
			}
		}
	}
}
