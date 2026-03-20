//
//  UITestsMockTests.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 19/03/2026.
//

import Testing
import Foundation
@testable import PyanMocking

@Suite("UITestsMock")
struct UITestsMockTests {

    enum TestMockID: String, UITestsMockIdentifier {
        case testService
    }

    final class TestMock: UITestsMock, @unchecked Sendable {
        static let id: TestMockID = .testService
        let value: String

        init(value: String) {
            self.value = value
        }

        static func fromEnvironment() -> TestMock {
            let config = environmentConfig()
            return TestMock(value: config.string(for: "value") ?? "default")
        }
    }

    @Test("Environment config returns a MockConfig") func environmentConfigReturnsConfig() {
        // Verify that environmentConfig returns a MockConfig (it won't crash)
        let config = TestMock.environmentConfig()
        // With no env var set, all lookups return nil
        #expect(config.string(for: "value") == nil)
    }

    @Test("fromEnvironment creates instance with defaults") func fromEnvironmentCreatesInstance() {
        let mock = TestMock.fromEnvironment()
        // Without environment variable, falls back to default
        #expect(mock.value == "default")
    }

    @Test("Mock ID matches expected value") func mockIdIsCorrect() {
        #expect(TestMock.id == .testService)
        #expect(TestMock.id.environmentKey == "MOCK_TESTSERVICE_CONFIG")
    }
}
