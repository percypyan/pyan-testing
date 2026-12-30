//
//  APICallMockTests.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 19/03/2026.
//

import Testing
import Foundation
@testable import  PyanMocking

@Suite("APICallMock")
struct APICallMockTests {

    struct MockError: Error, Equatable {
        let message: String
    }

    @Test("Success case returns value")
	func apiCallMockIsAsyncThrowableMethodResult() async throws {
        let mock: APICallMock<String> = .success("response")
        let value = try await mock.simulate()
        #expect(value == "response")
    }

    @Test("Failure case throws error")
	func apiCallMockFailure() async {
        let mock: APICallMock<String> = .failure(MockError(message: "network error"))
        await #expect(throws: MockError.self) {
            try await mock.simulate()
        }
    }
}
