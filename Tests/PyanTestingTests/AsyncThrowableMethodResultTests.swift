//
//  AsyncThrowableMethodResultTests.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 19/03/2026.
//


import Testing
import Foundation
import PyanTesting
@testable import PyanMocking

@Suite("AsyncThrowableMethodResult")
struct AsyncThrowableMethodResultTests {

    struct MockError: Error, Equatable {
        let message: String
    }

    @Test("Success returns value")
	func successReturnsValue() async throws {
        let result: AsyncThrowableMethodResult<String> = .success("hello")
        let value = try await result.simulate()
        #expect(value == "hello")
    }

    @Test("Failure throws error")
	func failureThrowsCorrectError() async {
        let error = MockError(message: "specific")
        let result: AsyncThrowableMethodResult<String> = .failure(error)
        await #expect {
            try await result.simulate()
        } throws: { thrownError in
            (thrownError as? MockError) == error
        }
    }

    @Test("Default duration is zero")
	func defaultDurationIsZero() {
        let result: AsyncThrowableMethodResult<String> = .success("test")
        #expect(result.duration == 0)
    }

    @Test("Custom duration is stored")
	func customDurationIsStored() {
        let result: AsyncThrowableMethodResult<String> = .success("test", duration: 2.0)
        #expect(result.duration == 2.0)
    }

    @Test("Nil duration defaults to zero")
	func nilDurationDefaultsToZero() {
        let result: AsyncThrowableMethodResult<String> = .success("test", duration: nil)
        #expect(result.duration == 0)
    }

    @Test("Failure stores duration")
	func failureWithDuration() {
        let error = MockError(message: "fail")
        let result: AsyncThrowableMethodResult<String> = .failure(error, duration: 1.0)
        #expect(result.duration == 1.0)
    }

    @Test("Void success simulates")
	func voidSuccess() async throws {
        let result: AsyncThrowableMethodResult<Void> = .success()
        try await result.simulate()
    }

    @Test("Void success stores duration")
	func voidSuccessWithDuration() {
        let result: AsyncThrowableMethodResult<Void> = .success(duration: 0.5)
        #expect(result.duration == 0.5)
    }

    @Test("Init from ThrowableMethodResult with duration")
	func initWithThrowableResult() {
        let throwable: ThrowableMethodResult<Int> = .success(42)
        let result = AsyncThrowableMethodResult(result: throwable, duration: 0.1)
        #expect(result.duration == 0.1)
    }

    @Test("Init from ThrowableMethodResult defaults duration to zero")
	func initWithThrowableResultNilDuration() {
        let throwable: ThrowableMethodResult<Int> = .success(42)
        let result = AsyncThrowableMethodResult(result: throwable)
        #expect(result.duration == 0)
    }

    @Test("Callback delivers success")
	func callbackSuccess() async throws {
        let result: AsyncThrowableMethodResult<String> = .success("callback")
		await confirmationWithTimeout { confirmed in
            result.simulate { callbackResult in
                switch callbackResult {
                case .success(let value):
                    #expect(value == "callback")
                case .failure:
                    Issue.record("Expected success, got failure")
                }
                confirmed()
            }
        }
    }

    @Test("Callback delivers failure")
	func callbackFailure() async {
        let error = MockError(message: "callback fail")
        let result: AsyncThrowableMethodResult<String> = .failure(error)
        await confirmationWithTimeout { confirmed in
            result.simulate { callbackResult in
                switch callbackResult {
                case .success:
                    Issue.record("Expected failure, got success")
                case .failure(let thrownError):
                    #expect((thrownError as? MockError) == error)
                }
                confirmed()
            }
        }
    }
}
