//
//  ConfirmationWithTimeoutTests.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 19/03/2026.
//

import Testing
import Foundation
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
}
