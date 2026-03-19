//
//  UITestsMockIdentifier.swift
//  PyanTesting
//
//  Created by Perceval Archimbaud on 03/12/2025.
//

#if DEBUG

import Foundation

/// Identifies a mock service so its configuration can be passed through the process environment.
///
/// Conform a `String`-backed enum to this protocol to automatically derive
/// environment keys with the ``environmentKey`` default implementation.
public protocol UITestsMockIdentifier {
	/// The environment variable key used to read or write the mock configuration.
	var environmentKey: String { get }
}

public extension UITestsMockIdentifier where Self: RawRepresentable<String> {
	/// Default key derived from the raw value: `MOCK_<RAWVALUE>_CONFIG`.
	var environmentKey: String { "MOCK_\(rawValue.uppercased())_CONFIG" }
}

#endif
