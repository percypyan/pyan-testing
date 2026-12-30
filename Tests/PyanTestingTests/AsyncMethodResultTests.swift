//
//  AsyncMethodResultTests.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 19/03/2026.
//

import Testing
import Foundation
import PyanTesting
@testable import PyanMocking

@Suite("AsyncMethodResult")
struct AsyncMethodResultTests {

    @Test("Simulate returns the stored value")
	func simulateReturnsValue() async {
        let result = AsyncMethodResult("hello")
        let value = await result.simulate()
        #expect(value == "hello")
    }

    @Test("Default duration is zero")
	func defaultDurationIsZero() {
        let result = AsyncMethodResult("test")
        #expect(result.duration == 0)
    }

    @Test("Custom duration is stored")
	func customDurationIsStored() {
        let result = AsyncMethodResult("test", duration: 1.5)
        #expect(result.duration == 1.5)
    }

    @Test("Nil duration defaults to zero")
	func nilDurationDefaultsToZero() {
        let result = AsyncMethodResult("test", duration: nil)
        #expect(result.duration == 0)
    }

    @Test("Void result stores duration")
	func voidResultWithDuration() {
        let result = AsyncMethodResult<Void>(duration: 0.5)
        #expect(result.duration == 0.5)
    }

    @Test("Callback-based simulate delivers value")
    func callbackBasedSimulate() async throws {
        let result = AsyncMethodResult<String>("callback test")

		await confirmationWithTimeout { confirmation in
			result.simulate { value in
				#expect(value == "callback test")
				confirmation()
			}
		}
    }

    @Test("Complex type returns correctly")
	func complexTypeReturns() async {
        let result = AsyncMethodResult([1, 2, 3])
        let value = await result.simulate()
        #expect(value == [1, 2, 3])
    }
}
