//
//  UITestsMockIdentifierTests.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 19/03/2026.
//


import Testing
import Foundation
@testable import PyanMocking

@Suite("UITestsMockIdentifier")
struct UITestsMockIdentifierTests {

    enum TestMockID: String, UITestsMockIdentifier {
        case myService
        case anotherService
    }

    struct CustomIdentifier: UITestsMockIdentifier {
        let environmentKey: String
    }

    @Test("Environment key derived from raw value")
	func environmentKeyDerivedFromRawValue() {
        #expect(TestMockID.myService.environmentKey == "MOCK_MYSERVICE_CONFIG")
    }

    @Test("Environment key is uppercased")
	func environmentKeyUppercased() {
        #expect(TestMockID.anotherService.environmentKey == "MOCK_ANOTHERSERVICE_CONFIG")
    }

    @Test("Custom environment key is preserved")
	func customEnvironmentKey() {
        let id = CustomIdentifier(environmentKey: "CUSTOM_KEY")
        #expect(id.environmentKey == "CUSTOM_KEY")
    }
}
