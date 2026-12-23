//
//  MockConfigTests.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 19/03/2026.
//


import Testing
import Foundation
@testable import PyanMocking

@Suite("MockConfig")
struct MockConfigTests {

    enum MockID: String, UITestsMockIdentifier {
        case testService
    }

    private func makeConfig(
        value: String,
        id: MockID = .testService
    ) -> MockConfig {
        let env = [id.environmentKey: value]
        return MockConfig(for: id, in: env)
    }

    // MARK: - Init / Parsing

    @Test("Parses key=value pairs separated by semicolons")
    func parsesKeyValuePairs() {
        let config = makeConfig(value: "a=1;b=2;c=3")
        #expect(config.string(for: "a") == "1")
        #expect(config.string(for: "b") == "2")
        #expect(config.string(for: "c") == "3")
    }

    @Test("Key without value defaults to true")
    func keyWithoutValueDefaultsToTrue() {
        let config = makeConfig(value: "isFailing")
        #expect(config.string(for: "isFailing") == "true")
		#expect(config.bool(for: "isFailing") == true)
    }

    @Test("Empty environment value produces empty config")
    func emptyEnvironmentValue() {
        let config = makeConfig(value: "")
        #expect(config.string(for: "anything") == nil)
    }

    @Test("Missing environment key produces empty config")
    func missingEnvironmentKey() {
        let config = MockConfig(for: MockID.testService, in: [:])
        #expect(config.string(for: "anything") == nil)
    }

    @Test("Only the first equals sign separates the key from the value")
    func valueKeepsItsEqualsSigns() {
        let config = makeConfig(value: "url=https://example.com/?q=1;next=2")
        #expect(config.string(for: "url") == "https://example.com/?q=1")
        #expect(config.string(for: "next") == "2")
    }

    @Test("Backslash escapes a separator or another backslash, and is literal elsewhere", arguments: [
        (#"\;a\;\;b"#, ";a;;b"),
        (#"C:\Users\me"#, #"C:\Users\me"#),
        (#"C:\\"#, #"C:\"#),
        (#"a\\\;b"#, #"a\;b"#),
        ("a%3Bb", "a%3Bb")
    ])
    func backslashEscapesSeparators(written: String, expected: String) {
        let config = makeConfig(value: "text=\(written);next=2")
        #expect(config.string(for: "text") == expected)
        #expect(config.string(for: "next") == "2")
    }

    @Test("Item without a key is ignored")
    func itemWithoutKeyIsIgnored() {
        let config = makeConfig(value: "=orphan;next=2")
        #expect(config.string(for: "") == nil)
        #expect(config.string(for: "next") == "2")
    }

    // MARK: - bool(for:)

    @Test("bool returns true for truthy values", arguments: ["true", "TRUE", "True", "on", "ON", "yes", "YES"])
    func boolTruthyValues(value: String) {
        let config = makeConfig(value: "flag=\(value)")
        #expect(config.bool(for: "flag") == true)
    }

    @Test("bool returns false for non-truthy values", arguments: ["false", "0", "off", "no", "random"])
    func boolFalsyValues(value: String) {
        let config = makeConfig(value: "flag=\(value)")
        #expect(config.bool(for: "flag") == false)
    }

    @Test("bool returns nil for missing key")
    func boolMissingKey() {
        let config = makeConfig(value: "other=true")
        #expect(config.bool(for: "flag") == nil)
    }

    // MARK: - string(for:)

    @Test("string returns raw value")
    func stringReturnsRawValue() {
        let config = makeConfig(value: "name=hello")
        #expect(config.string(for: "name") == "hello")
    }

    @Test("string returns nil for missing key")
    func stringMissingKey() {
        let config = makeConfig(value: "a=1")
        #expect(config.string(for: "b") == nil)
    }

    // MARK: - double(for:)

    @Test("double parses valid number")
    func doubleValidNumber() {
        let config = makeConfig(value: "delay=1.5")
        #expect(config.double(for: "delay") == 1.5)
    }

    @Test("double returns nil for non-numeric value")
    func doubleNonNumeric() {
        let config = makeConfig(value: "delay=abc")
        #expect(config.double(for: "delay") == nil)
    }

    @Test("double returns nil for missing key")
    func doubleMissingKey() {
        let config = makeConfig(value: "other=1")
        #expect(config.double(for: "delay") == nil)
    }

    // MARK: - int(for:)

    @Test("int parses valid integer")
    func intValidInteger() {
        let config = makeConfig(value: "count=42")
        #expect(config.int(for: "count") == 42)
    }

    @Test("int returns nil for floating point value")
    func intFloatingPoint() {
        let config = makeConfig(value: "count=3.14")
        #expect(config.int(for: "count") == nil)
    }

    @Test("int returns nil for non-numeric value")
    func intNonNumeric() {
        let config = makeConfig(value: "count=abc")
        #expect(config.int(for: "count") == nil)
    }

    @Test("int returns nil for missing key")
    func intMissingKey() {
        let config = makeConfig(value: "other=1")
        #expect(config.int(for: "count") == nil)
    }

    // MARK: - date(for:)

    @Test("date parses valid ISO 8601 string")
    func dateValidISO8601() {
        let config = makeConfig(value: "at=2025-01-15T10:30:00Z")
        let date = config.date(for: "at")
        #expect(date != nil)

        let calendar = Calendar(identifier: .gregorian)
        let components = calendar.dateComponents(in: .gmt, from: date!)
        #expect(components.year == 2025)
        #expect(components.month == 1)
        #expect(components.day == 15)
    }

    @Test("date returns nil for invalid date string")
    func dateInvalid() {
        let config = makeConfig(value: "at=not-a-date")
        #expect(config.date(for: "at") == nil)
    }

    @Test("date returns nil for missing key")
    func dateMissingKey() {
        let config = makeConfig(value: "other=1")
        #expect(config.date(for: "at") == nil)
    }

    // MARK: - apiCall

    @Test("apiCall returns success with parsed response")
    func apiCallSuccess() async throws {
        let config = makeConfig(value: "count=5")
        let mock = config.apiCall { cfg in
            cfg.int(for: "count") ?? 0
        }
        let result = try await mock.simulate()
        #expect(result == 5)
    }

    @Test("apiCall returns failure when parser throws")
    func apiCallFailure() async {
        let config = makeConfig(value: "ignored=1")
        let mock: APICallMock<Int> = config.apiCall { _ in
            throw MockError.simulated
        }
        await #expect(throws: MockError.self) {
            try await mock.simulate()
        }
    }

    @Test("apiCall scopes config to identifier")
    func apiCallScoped() async throws {
        let config = makeConfig(value: "fetch.count=10;count=1")
        let mock = config.apiCall(identifier: "fetch") { cfg in
            cfg.int(for: "count") ?? 0
        }
        let result = try await mock.simulate()
        #expect(result == 10)
    }

    @Test("apiCall reads duration from scoped config")
    func apiCallScopedDuration() {
        let config = makeConfig(value: "fetch.duration=2.0")
        let mock = config.apiCall(identifier: "fetch") { _ in "ok" }
        #expect(mock.duration == 2.0)
    }

    @Test("apiCall falls back to root duration")
    func apiCallRootDuration() {
        let config = makeConfig(value: "duration=1.5")
        let mock = config.apiCall(identifier: "fetch") { _ in "ok" }
        #expect(mock.duration == 1.5)
    }

    @Test("apiCall scoped duration takes priority over root duration")
    func apiCallScopedDurationPriority() {
        let config = makeConfig(value: "fetch.duration=3.0;duration=1.0")
        let mock = config.apiCall(identifier: "fetch") { _ in "ok" }
        #expect(mock.duration == 3.0)
    }

    // MARK: - asyncThrowableMethod

    @Test("asyncThrowableMethod returns success")
    func asyncThrowableMethodSuccess() async throws {
        let config = makeConfig(value: "value=hello")
        let mock = config.asyncThrowableMethod { cfg in
            cfg.string(for: "value") ?? ""
        }
        let result = try await mock.simulate()
        #expect(result == "hello")
    }

    @Test("asyncThrowableMethod returns failure when parser throws")
    func asyncThrowableMethodFailure() async {
        let config = makeConfig(value: "ignored=1")
        let mock: AsyncThrowableMethodResult<String> = config.asyncThrowableMethod { _ in
            throw MockError.simulated
        }
        await #expect(throws: MockError.self) {
            try await mock.simulate()
        }
    }

    @Test("asyncThrowableMethod scopes config and reads duration")
    func asyncThrowableMethodScoped() async throws {
        let config = makeConfig(value: "op.value=scoped;op.duration=0.001")
        let mock = config.asyncThrowableMethod(identifier: "op") { cfg in
            cfg.string(for: "value") ?? ""
        }
        #expect(mock.duration == 0.001)
        let result = try await mock.simulate()
        #expect(result == "scoped")
    }

    // MARK: - asyncMethod

    @Test("asyncMethod returns result")
    func asyncMethodSuccess() async {
        let config = makeConfig(value: "count=7")
        let mock = config.asyncMethod { cfg in
            cfg.int(for: "count") ?? 0
        }
        let result = await mock.simulate()
        #expect(result == 7)
    }

    @Test("asyncMethod scopes config and reads duration")
    func asyncMethodScoped() async {
        let config = makeConfig(value: "op.count=3;op.duration=0.001")
        let mock = config.asyncMethod(identifier: "op") { cfg in
            cfg.int(for: "count") ?? 0
        }
        #expect(mock.duration == 0.001)
        let result = await mock.simulate()
        #expect(result == 3)
    }

    @Test("asyncMethod falls back to root duration")
    func asyncMethodRootDuration() {
        let config = makeConfig(value: "duration=0.8")
        let mock = config.asyncMethod(identifier: "op") { _ in "ok" }
        #expect(mock.duration == 0.8)
    }

    // MARK: - throwableMethod

    @Test("throwableMethod returns success")
    func throwableMethodSuccess() throws {
        let config = makeConfig(value: "value=42")
        let mock = config.throwableMethod { cfg in
            cfg.int(for: "value") ?? 0
        }
        let result = try mock.simulate()
        #expect(result == 42)
    }

    @Test("throwableMethod returns failure when parser throws")
    func throwableMethodFailure() {
        let config = makeConfig(value: "ignored=1")
        let mock: ThrowableMethodResult<Int> = config.throwableMethod { _ in
            throw MockError.simulated
        }
        #expect(throws: MockError.self) {
            try mock.simulate()
        }
    }

    @Test("throwableMethod scopes config to identifier")
    func throwableMethodScoped() throws {
        let config = makeConfig(value: "op.value=scoped;value=root")
        let mock = config.throwableMethod(identifier: "op") { cfg in
            cfg.string(for: "value") ?? ""
        }
        let result = try mock.simulate()
        #expect(result == "scoped")
    }

    // MARK: - scoped

    @Test("scoped returns value from scoped config")
    func scopedReturnsValue() {
        let config = makeConfig(value: "section.key=nested")
        let value: String = config.scoped(identifier: "section") { cfg in
            cfg.string(for: "key") ?? ""
        }
        #expect(value == "nested")
    }
}

// MARK: - Helpers

private enum MockError: Error {
    case simulated
}

