//
//  MockConfigCoding.swift
//  PyanMocking
//
//  Created by Perceval Archimbaud on 22/12/2026.
//

/// The `key=value;key=value` format shared by the writing and reading sides of a mock configuration.
///
/// A backslash escapes a semicolon, an equals sign or another backslash. Before any other
/// character, it is an ordinary one. An equals sign only needs escaping in a key.
package enum MockConfigCoding {
	package static func encode(key: String, value: String) -> String {
		let key = key.replacing(/[\\;=]/) { "\\\($0.output)" }
		let value = value.replacing(/[\\;]/) { "\\\($0.output)" }
		return "\(key)=\(value)"
	}

	/// Reads a key without an equals sign as `"true"`.
	package static func decode(_ configuration: String) -> [String: String] {
		var config: [String: String] = [:]
		for item in items(in: configuration) {
			let rawKey = rawKey(of: item)
			guard !rawKey.isEmpty else { continue }
			let hasValue = rawKey.endIndex < item.endIndex
			config[unescape(rawKey)] = hasValue ? unescape(item[rawKey.endIndex...].dropFirst()) : "true"
		}
		return config
	}

	/// Returns `configuration` without any of the values it holds for `key`.
	package static func removing(_ key: String, from configuration: String) -> String {
		items(in: configuration).filter { unescape(rawKey(of: $0)) != key }.joined(separator: ";")
	}

	private static func items(in configuration: String) -> [Substring] {
		configuration.matches(of: /(?:\\[\\;=]|[^;])+/).map(\.output)
	}

	private static func rawKey(of item: Substring) -> Substring {
		item.prefixMatch(of: /(?:\\[\\;=]|[^=])+/)?.output ?? ""
	}

	private static func unescape(_ text: Substring) -> String {
		String(text.replacing(/\\([\\;=])/) { $0.output.1 })
	}
}
