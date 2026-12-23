//
//  MockEnvironmentTests.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 22/12/2026.
//

import Foundation
import PyanTesting
import Testing
@testable import PyanMocking

@Suite("MockEnvironment")
struct MockEnvironmentTests {
	enum MockID: String, UITestsMockIdentifier {
		case firstService
		case secondService
	}

	@Test("Text value is read back unchanged", arguments: [
		"hello",
		"",
		"https://example.com/?q=1&page=2",
		"YWJj==",
		"first;second=2",
		"100%",
		"a%3Bb",
		#"C:\Users\"#,
		#"\\server\share"#,
		#"\;first\\;second\="#
	])
	func textValueIsReadBackUnchanged(value: String) {
		var environment = MockEnvironment([:])
		environment.set("text", value: value, for: MockID.firstService)
		environment.set("next", value: "kept", for: MockID.firstService)

		let config = MockConfig(for: MockID.firstService, in: environment.variables)
		#expect(config.string(for: "text") == value)
		#expect(config.string(for: "next") == "kept")
	}

	@Test("Key containing separators is read back unchanged")
	func keyWithSeparatorsIsReadBackUnchanged() {
		var environment = MockEnvironment([:])
		environment.set(#"a=b;c\"#, value: "found", for: MockID.firstService)

		let config = MockConfig(for: MockID.firstService, in: environment.variables)
		#expect(config.string(for: #"a=b;c\"#) == "found")
	}

	@Test("Date value is read back as the same date")
	func dateValueIsReadBack() {
		let date = Date(timeIntervalSince1970: 1_736_937_000)
		var environment = MockEnvironment([:])
		environment.set("at", value: date, for: MockID.firstService)

		let config = MockConfig(for: MockID.firstService, in: environment.variables)
		#expect(config.date(for: "at") == date)
	}

	@Test("Last value set for a key wins")
	func lastValueWins() {
		var environment = MockEnvironment([:])
		environment.set("count", value: 1, for: MockID.firstService)
		environment.set("count", value: 2, for: MockID.firstService)

		let config = MockConfig(for: MockID.firstService, in: environment.variables)
		#expect(config.int(for: "count") == 2)
	}

	@Test("Optional value is read back as the value it holds")
	func optionalValueIsReadBackUnwrapped() {
		let nickname: String? = "Jane"
		var environment = MockEnvironment([:])
		environment.set("nickname", value: nickname, for: MockID.firstService)

		let config = MockConfig(for: MockID.firstService, in: environment.variables)
		#expect(config.string(for: "nickname") == "Jane")
	}

	@Test("Nil value is read back as nil")
	func nilValueIsReadBackAsNil() {
		let nickname: String? = nil
		var environment = MockEnvironment([:])
		environment.set("nickname", value: nickname, for: MockID.firstService)

		let config = MockConfig(for: MockID.firstService, in: environment.variables)
		#expect(config.string(for: "nickname") == nil)
	}

	@Test("Nil value removes every earlier value of its key only")
	func nilValueRemovesEarlierValues() {
		let noValue: String? = nil
		let inherited = #"a\=b=1;a=kept;a\=b=2;text=x\;a\=b=3;flag"#
		var environment = MockEnvironment([MockID.firstService.environmentKey: inherited])
		environment.set("a=b", value: noValue, for: MockID.firstService)

		let config = MockConfig(for: MockID.firstService, in: environment.variables)
		#expect(config.string(for: "a=b") == nil)
		#expect(config.string(for: "a") == "kept")
		#expect(config.string(for: "text") == "x;a=b=3")
		#expect(config.bool(for: "flag") == true)
	}

	@Test("Environment starts from the current process's variables by default")
	func startsFromCurrentProcessByDefault() {
		// Compared outside the expectation, so that a failure doesn't print the machine's variables.
		let isInherited = MockEnvironment().variables == ProcessInfo.processInfo.environment
		#expect(isInherited)
	}

	@Test("Inherited configuration of a mock is completed")
	func inheritedConfigurationIsCompleted() {
		var environment = MockEnvironment([MockID.firstService.environmentKey: "isFailing=true"])
		environment.set("count", value: 1, for: MockID.firstService)

		let config = MockConfig(for: MockID.firstService, in: environment.variables)
		#expect(config.bool(for: "isFailing") == true)
		#expect(config.int(for: "count") == 1)
	}

	@Test("Each mock gets its own variable, next to the inherited ones")
	func mocksAndInheritedVariablesAreKeptApart() {
		var environment = MockEnvironment(["PATH": "/usr/bin"])
		environment.set("count", value: 1, for: MockID.firstService)
		environment.set("count", value: 2, for: MockID.secondService)

		#expect(environment.variables == [
			"PATH": "/usr/bin",
			"MOCK_FIRSTSERVICE_CONFIG": "count=1",
			"MOCK_SECONDSERVICE_CONFIG": "count=2"
		])
	}
}
