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
        try await confirmationWithTimeout(timeout: .seconds(1)) { confirm in
            try await Task.sleep(for: .milliseconds(10))
            confirm()
        }
    }

    @Test("Deferred multiple async confirmations complete")
    func deferredMultipleAsyncConfirmationsComplete() async throws {
        try await confirmationWithTimeout(expectedCount: 2, timeout: .seconds(1)) { confirm in
            async let first: Void = {
                try await Task.sleep(for: .milliseconds(10))
                confirm()
            }()
            async let second: Void = {
                try await Task.sleep(for: .milliseconds(20))
                confirm()
            }()
            _ = try await (first, second)
        }
    }

    // MARK: - Throwing variant

    @Test("Throwing variant completes on confirmation")
    func throwingVariantCompletes() async throws {
        let body: @Sendable (@Sendable @escaping () -> Void) async throws -> Void = { confirm in
            confirm()
        }
        try await confirmationWithTimeout(timeout: .seconds(1), body: body)
    }

    @Test("Throwing variant completes with multiple confirmations")
    func throwingVariantMultipleConfirmations() async {
        let body: @Sendable (@Sendable @escaping () -> Void) async throws -> Void = { confirm in
            confirm()
            confirm()
        }
        try! await confirmationWithTimeout(expectedCount: 2, timeout: .seconds(1), body: body)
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
			try await _confirmationWithTimeout(timeout: .milliseconds(10)) { _ in
				try? await Task.sleep(for: .milliseconds(100))
				throw TestError()
			}
		}
	}
}
