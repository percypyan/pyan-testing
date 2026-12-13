//
//  ConfirmationWithTimeoutTests.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 19/03/2026.
//

import Testing
import Foundation
import Synchronization
@testable import PyanTesting

@Suite("ConfirmationWithTimeout")
struct ConfirmationWithTimeoutTests {

    // MARK: - Non-throwing variant

    @Test("Single confirmation completes")
    func singleConfirmationCompletes() async {
        await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
            confirm()
        }
    }

    @Test("Multiple confirmations complete")
    func multipleConfirmationsComplete() async {
        await confirmationWithTimeout(expectedCount: 3, timeout: .seconds(1)) { confirm in
            confirm()
            confirm()
            confirm()
        }
    }

    @Test("Async confirmation completes")
    func asyncConfirmationCompletes() async throws {
		await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
			_ = await Task(priority: .background) { confirm() }.result
        }
    }

	@Test("Sequence of async confirmation completes")
	func sequenceOfConfirmationCompletes() async throws {
		await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
			_ = await Task(priority: .background) { confirm() }.result
		}
		await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
			_ = await Task(priority: .background) { confirm() }.result
		}
		await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
			_ = await Task(priority: .background) { confirm() }.result
		}
	}

    @Test("Deferred multiple async confirmations complete")
    func deferredMultipleAsyncConfirmationsComplete() async throws {
        await confirmationWithTimeout(expectedCount: 3, timeout: .seconds(1)) { confirm in
			Task(priority: .background) { confirm() }
			Task(priority: .background) { confirm() }
			Task(priority: .background) { confirm() }
        }
    }

    // MARK: - Throwing variant

    @Test("Throwing variant completes on confirmation")
    func throwingVariantCompletes() async throws {
		try await confirmationWithTimeout(timeout: .seconds(1)) { confirm throws in
			confirm()
		}
    }

    @Test("Throwing variant completes with multiple confirmations")
    func throwingVariantMultipleConfirmations() async throws {
		try await confirmationWithTimeout(expectedCount: 2, timeout: .seconds(1)) { confirm throws in
			confirm()
			confirm()
		}
    }

    @Test("Throwing variant rethrows error from body")
    func throwingVariantRethrowsError() async {
        struct TestError: Error, Equatable {}
        await #expect(throws: TestError.self) {
            try await confirmationWithTimeout(timeout: .seconds(1)) { _ in
                throw TestError()
            }
        }
    }

	@Test("Error is not rethrown if timeout occurs first")
	func throwingVariantDoNotRethrowsErrorIfTimeout() async {
		struct TestError: Error, Equatable {}
		await #expect(throws: ConfirmationWithTimeoutError.self) {
			// We test internal method to get the error instead of the Issue
			try await _confirmationWithTimeout(expectedCount: 1, timeout: .zero) { _ in
				try? await Task.sleep(for: .seconds(1))
				throw TestError()
			}
		}
	}

	@Test("Error is not rethrown if the expected count is reached first")
	func throwingVariantDoesNotRethrowErrorAfterCompletion() async throws {
		struct TestError: Error {}
		try await confirmationWithTimeout(timeout: .milliseconds(50)) { confirm in
			confirm()
			throw TestError()
		}
	}

	// MARK: - Count mismatch

	@Test("Missing confirmations record a timeout issue")
	func missingConfirmationsRecordTimeoutIssue() async {
		await withKnownIssue {
			await confirmationWithTimeout(expectedCount: 2, timeout: .milliseconds(20)) { confirm in
				confirm()
			}
		} matching: { issue in
			issue.comments == ["Confirmation timed out (exceeded 0.02 seconds): expected 2 confirmations, but 1 was made."]
		}
	}

	@MainActor
	@Test("Confirmation beyond the expected count during the call records an issue")
	func extraConfirmationDuringCallRecordsIssue() async {
		await withKnownIssue {
			// The body holds the main actor until both confirmations are made,
			// so this test cannot resume before the second one.
			await confirmationWithTimeout(timeout: .milliseconds(50)) { @MainActor confirm in
				confirm()
				confirm()
			}
		} matching: { issue in
			issue.isExtraConfirmation
		}
	}

	@Test("Confirmation after the call returned records an issue at the call's source location")
	func confirmationAfterReturnRecordsIssueAtCallSite() async {
		let callSite = SourceLocation(fileID: "PyanTestingTests/Caller.swift", filePath: "/Caller.swift", line: 12, column: 7)
		let savedConfirm = Mutex<(@Sendable () -> Void)?>(nil)
		await withKnownIssue {
			await confirmationWithTimeout(timeout: .milliseconds(50), body: { confirm in
				savedConfirm.withLock { $0 = confirm }
				confirm()
			}, sourceLocation: callSite)
			savedConfirm.withLock { $0 }?()
		} matching: { issue in
			issue.isExtraConfirmation && issue.sourceLocation == callSite
		}
	}

	@Test("No confirmation when none is expected passes once the timeout elapses")
	func noConfirmationWhenNoneExpectedPassesAfterTimeout() async {
		let elapsed = await ContinuousClock().measure {
			await confirmationWithTimeout(expectedCount: 0, timeout: .milliseconds(20)) { _ in }
		}
		#expect(elapsed >= .milliseconds(20))
	}

	@Test("Confirmation when none is expected records an issue")
	func confirmationWhenNoneExpectedRecordsIssue() async {
		await withKnownIssue {
			await confirmationWithTimeout(expectedCount: 0, timeout: .milliseconds(20)) { confirm in
				confirm()
			}
		} matching: { issue in
			issue.isExtraConfirmation
		}
	}
}

private extension Issue {
	var isExtraConfirmation: Bool {
		comments == ["Confirmation was called after the expected count was already reached."]
	}
}
