//
//  ThrowableMethodResultTests.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 19/03/2026.
//

import Testing
import Foundation
@testable import PyanMocking

@Suite("ThrowableMethodResult")
struct ThrowableMethodResultTests {

    struct MockError: Error, Equatable {
        let message: String
    }

    @Test("Success returns value")
	func successReturnsValue() throws {
        let result: ThrowableMethodResult<String> = .success("hello")
        let value = try result.simulate()
        #expect(value == "hello")
    }

    @Test("Failure throws error")
	func failureThrowsCorrectError() {
        let error = MockError(message: "specific")
        let result: ThrowableMethodResult<String> = .failure(error)
        #expect {
            try result.simulate()
        } throws: { thrownError in
            (thrownError as? MockError) == error
        }
    }

    @Test("Success with complex type")
	func successWithComplexType() throws {
        let result: ThrowableMethodResult<[Int]> = .success([1, 2, 3])
        let value = try result.simulate()
        #expect(value == [1, 2, 3])
    }
}
